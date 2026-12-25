# frozen_string_literal: true

module Ruby
  module Gbc
    # The whole machine: builds its parts for a cartridge, connects them, and runs them together. The CPU makes the time
    # pass, and the devices catch up with it (docs/architecture.md, Clock model).
    class Console
      attr_reader :bus, :cpu, :interrupts

      # `model` is which console it is: `Dmg`, `Cgb` or `Cgb::NonCgbMode`. `link` is what is at the other end of the
      # cable of the serial port. `colours` are those of the screen, as the method `picture` of the model takes them, or
      # nil for its own.
      def initialize(cartridge:, model: Dmg, link: Serial::NothingConnected.new, colours: nil)
        @mapper = Mappers.build(cartridge)
        @bus = Bus.new(mapper: @mapper, work_ram_banks: model::WORK_RAM_BANKS)
        @interrupts = InterruptController.new(requested: model::INTERRUPTS_REQUESTED_AFTER_BOOT)
        @system_counter = SystemCounter.new(clock: @bus, start: model::SYSTEM_COUNTER_AFTER_BOOT)
        @timer = Timer.new(clock: @bus, system_counter: @system_counter, interrupts: @interrupts)
        @serial = Serial.new(clock: @bus, system_counter: @system_counter, interrupts: @interrupts, link:, model:)
        @apu = model.sound_after_boot(clock: @bus, system_counter: @system_counter)
        @ppu = build_ppu(cartridge, model, colours)
        @joypad = Joypad.new(interrupts: @interrupts, selection: model::JOYPAD_SELECTION_AFTER_BOOT)
        registers = model.registers_after_boot(cartridge.header)
        @cpu = Cpu.new(bus: @bus, interrupts: @interrupts, joypad: @joypad, registers:)
        connect_devices
        connect_picture
        @ppu.video_memory.load(model.video_memory_after_boot(cartridge))
        connect_what_depends_on(model)
      end

      # Runs one instruction, or one machine cycle of a CPU at rest.
      def step
        @cpu.step
        return look_at_rest unless @cpu.running?

        dot = @bus.next_access_dot
        return if dot < @interrupts.next_deadline

        @interrupts.catch_up_devices(dot)
        @cpu.make_way_for_copy if @video_dma.requested?
      end

      # The buttons that are held from now on, as one number: the sum of those of `Joypad`. Whoever plays gives them
      # before each frame. In `STOP`, a button is what makes the clocks go on.
      def buttons=(held)
        @joypad.buttons = held
        @system_counter.release if @cpu.wakes_up?
      end

      # Runs until a frame ends, which is when VBlank starts, and to the end of the instruction that was running. With
      # the LCD off there is no VBlank, and a frame ends when the time of one has passed.
      def run_frame
        frames = @ppu.frames
        step_or_rest while @ppu.frames == frames
        @apu.finish_frame
      end

      # The picture of the last frame that ended: 160 × 144 colours of 15 bits, row by row. It is valid until the next
      # frame ends (docs/architecture.md, Frame buffer contract).
      def frame_buffer = @ppu.frame_buffer

      # The sound of the last frame that ended: 48 000 samples a second, each with its left and its right, from -32 768
      # to 32 767. Their count changes from frame to frame.
      def samples = @apu.samples

      # A copy of the RAM that the battery of the cartridge keeps, or nil when there is no battery. When it keeps only a
      # clock, the copy is empty.
      def battery_ram = @mapper.battery_ram

      # Gives the cartridge the RAM that its battery kept. Raises ArgumentError when it has another size. Only for a
      # cartridge with a battery: one whose `battery_ram` is not nil.
      def battery_ram=(bytes)
        @mapper.battery_ram = bytes
      end

      # The clock of the cartridge, or nil when there is none (`Mappers::RealTimeClock`).
      def real_time_clock = @mapper.real_time_clock

      private

      def build_ppu(cartridge, model, colours)
        picture = model.picture(cartridge.header, colours)

        Ppu.new(clock: @bus, interrupts: @interrupts, picture:, state: model::PICTURE_AFTER_BOOT, model:)
      end

      def connect_devices
        @mapper.real_time_clock&.follow(@bus)
        @bus.connect(InterruptController::ADDRESSES, @interrupts)
        @bus.connect(SystemCounter::ADDRESSES, @system_counter)
        @bus.connect(Timer::ADDRESSES, @timer)
        @bus.connect(Serial::ADDRESSES, @serial)
        @bus.connect(Joypad::ADDRESSES, @joypad)
        @bus.connect(Apu::ADDRESSES, @apu)
        @bus.connect(Apu::WAVE_RAM_ADDRESSES, @apu)
        @system_counter.attach(@timer)
        @system_counter.attach(@serial)
        @system_counter.attach(@apu)
        @interrupts.attach(@timer)
        @interrupts.attach(@serial)
      end

      def connect_picture
        @bus.connect(Ppu::ADDRESSES, @ppu)
        @bus.connect_picture_memories(video_memory: @ppu.video_memory, object_memory: @ppu.object_memory)
        @interrupts.attach(@ppu)
      end

      def connect_what_depends_on(model)
        @dots_until_look_at_rest = model::DOTS_UNTIL_LOOK_AT_REST
        oam_dma = model.oam_dma(bus: @bus, object_memory: @ppu.object_memory)
        @bus.connect(OamDma::ADDRESSES, oam_dma)
        clocks = { system_counter: @system_counter, interrupts: @interrupts }
        @video_dma = model.video_dma(bus: @bus, interrupts: @interrupts, ppu: @ppu, oam_dma:)
        speed_switch = model.speed_switch(bus: @bus, cpu: @cpu, ppu: @ppu, oam_dma:, video_dma: @video_dma, **clocks)
        @cpu.speed_switch = speed_switch
        @cpu.video_dma = @video_dma
        model
          .own_registers(bus: @bus, ppu: @ppu, apu: @apu, speed_switch:, video_dma: @video_dma)
          .each { |address, register| @bus.connect([address], register) }
      end

      # A CPU that runs looks at the interrupts at the end of the machine cycle that fetches the next instruction, and
      # gives that instruction up if there is one. So in `step` the devices tell now what they will request until then.
      # No program can see it too early, because the first access of an instruction comes after its fetch. A CPU at rest
      # fetches nothing, and looks sooner. (docs/architecture.md, Clock model)
      def look_at_rest
        @system_counter.hold if @cpu.stopped?
        dot = @bus.elapsed_dots + @dots_until_look_at_rest
        @interrupts.catch_up_devices(dot) if dot >= @interrupts.next_deadline
      end

      # A CPU at rest does nothing until a device interrupts it, so the time goes straight to when one will.
      def step_or_rest
        return step if @cpu.running? || @cpu.wakes_up?

        @bus.idle_until(@interrupts.next_deadline - @dots_until_look_at_rest)
        look_at_rest
      end
    end
  end
end

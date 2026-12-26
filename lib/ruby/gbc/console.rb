# frozen_string_literal: true

module Ruby
  module Gbc
    # The whole machine: builds its parts for a cartridge, connects them, and runs them together. The CPU makes the time
    # pass, and the devices catch up with it (docs/architecture.md, Clock model).
    class Console
      attr_reader :bus, :cpu, :interrupts

      # `model` is which console it is: `Dmg`, `Cgb` or `Cgb::NonCgbMode`. `link` is what is at the other end of the
      # cable of the serial port. `colours` are those of the screen, as the method `picture` of the model takes them, or
      # nil for its own. `boot_rom` has the bytes of the program that runs first (`BootRom`); with none, the console
      # starts in the state that it leaves.
      def initialize(cartridge:, model: Dmg, link: Serial::NothingConnected.new, colours: nil, boot_rom: nil)
        @header = cartridge.header
        @rom = cartridge.rom
        @colours = colours
        start = boot_rom ? Start::TurnedOn.new(model) : Start::AfterBoot.new(model, cartridge)
        @model = start.model
        @mapper = Mappers.build(cartridge)
        build_devices(start, link)
        connect_devices
        connect_picture
        @ppu.video_memory.load(start.video_memory)
        connect_oam_dma
        connect_what_depends_on_mode
        connect_boot_rom(boot_rom) if boot_rom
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

      # Whether the boot ROM still runs, and so the game did not start.
      def booting? = !@boot_registers.nil?

      # Everything that the console has now but the ROM, as the bytes that `restore` takes. Only for a game that
      # started, and so is not `booting?`.
      def snapshot
        @mapper.rom = nil
        Marshal.dump(parts)
      ensure
        @mapper.rom = @rom
      end

      # Goes back to the moment of a snapshot, of this console or of another with the same cartridge and model. Its
      # parts are replaced by those, so nobody outside may hold one. `Marshal` can build any object, so this is only
      # for bytes that came from `snapshot` (https://docs.ruby-lang.org/en/master/Marshal.html). When they did not, it
      # raises ArgumentError, or what `Marshal.load` raises, and changes nothing.
      def restore(snapshot)
        restored = Marshal.load(snapshot) # rubocop:disable Security/MarshalLoad
        is_a_console = restored.is_a?(Array) && restored.size == parts.size
        raise ArgumentError, 'these are not the parts of a console' unless is_a_console

        @model, @mapper, @bus, @interrupts, @system_counter, @apu, @ppu, @joypad, @cpu, @video_dma = restored
        @mapper.rom = @rom
        @dots_until_look_at_rest = @model::DOTS_UNTIL_LOOK_AT_REST
        @boot_registers = nil
      end

      private

      # Those that the console uses while it runs. They hold all the others.
      def parts = [@model, @mapper, @bus, @interrupts, @system_counter, @apu, @ppu, @joypad, @cpu, @video_dma]

      def build_devices(start, link)
        @bus = Bus.new(mapper: @mapper, work_ram_banks: @model::WORK_RAM_BANKS)
        @interrupts = InterruptController.new(requested: start.interrupts_requested)
        @system_counter = SystemCounter.new(clock: @bus, start: start.system_counter)
        clocks = { clock: @bus, system_counter: @system_counter }
        @timer = Timer.new(**clocks, interrupts: @interrupts)
        @serial = Serial.new(**clocks, interrupts: @interrupts, link:, model: @model)
        @apu = start.sound(**clocks)
        picture = @model.picture(@header, @colours)
        @ppu = Ppu.new(clock: @bus, interrupts: @interrupts, picture:, state: start.picture, model: @model)
        @joypad = Joypad.new(interrupts: @interrupts, selection: start.joypad_selection)
        @cpu = Cpu.new(bus: @bus, interrupts: @interrupts, joypad: @joypad, registers: start.registers)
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

      def connect_oam_dma
        @oam_dma = @model.oam_dma(bus: @bus, object_memory: @ppu.object_memory)
        @bus.connect(OamDma::ADDRESSES, @oam_dma)
      end

      # What the two modes of the Color do not have in common.
      def connect_what_depends_on_mode
        @dots_until_look_at_rest = @model::DOTS_UNTIL_LOOK_AT_REST
        parts = { bus: @bus, interrupts: @interrupts, ppu: @ppu, oam_dma: @oam_dma }
        @video_dma = @model.video_dma(**parts)
        @speed_switch = @model
          .speed_switch(**parts, system_counter: @system_counter, cpu: @cpu, video_dma: @video_dma)
        @cpu.speed_switch = @speed_switch
        @cpu.video_dma = @video_dma
        devices = { speed_switch: @speed_switch, video_dma: @video_dma }
        @own_registers = @model.own_registers(bus: @bus, ppu: @ppu, apu: @apu, **devices)
        connect_registers(@own_registers)
      end

      def connect_registers(registers)
        registers.each { |address, register| @bus.connect([address], register) }
      end

      def connect_boot_rom(boot_rom)
        overlay = BootRom::Overlay.new(boot_rom:, mapper: @mapper) { hand_over }
        @boot_registers = @model.boot_registers
        connect_registers(@boot_registers)
        @bus.connect(BootRom::Overlay::ADDRESSES, overlay)
        @bus.mapper = overlay
      end

      # The boot ROM unmapped itself, and nothing brings it back until the console is turned on again.
      def hand_over
        @bus.mapper = @mapper
        @bus.disconnect([*BootRom::Overlay::ADDRESSES, *@boot_registers.keys])
        game_model = @model.mode_chosen_in(@boot_registers)
        change_mode(game_model) unless game_model == @model
        @boot_registers = nil
      end

      # The Color goes to the mode of the games of the original, for good. The parts that are not the same in it are
      # replaced here, once, so that nobody asks for the mode while the game runs (docs/architecture.md, Boot and
      # revisions). All its registers are in CGB mode too, and keep their values. An HDMA that did not end is
      # lost. The rest is for a boot ROM that leaves the normal speed, the first bank of each memory and no transfer in
      # the serial port, as SameBoy's does.
      def change_mode(model)
        last_registers = @own_registers
        @model = model
        picture = model.picture(@header, @colours || model.palettes_in(last_registers))
        @ppu.draw_with(model:, picture:)
        @serial.model = model
        @bus.disconnect(last_registers.keys)
        [@video_dma, @speed_switch].each { |device| @interrupts.detach(device) }
        connect_what_depends_on_mode
        @own_registers.each do |address, register|
          register.write(address, last_registers.fetch(address).read(address))
        end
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

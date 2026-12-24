# frozen_string_literal: true

module Ruby
  module Gbc
    # The whole machine: builds its parts for a cartridge, connects them, and runs them together. The CPU makes the time
    # pass, and the devices catch up with it (docs/architecture.md, Clock model).
    class Console
      # A CPU at rest looks at the interrupts in the middle of each machine cycle, and not at its end
      # (docs/architecture.md, Clock model).
      DOTS_UNTIL_LOOK_AT_REST = 2

      attr_reader :bus, :cpu, :interrupts

      # `link` is what is at the other end of the cable of the serial port, and `shades` are the colours of white, light
      # grey, dark grey and black.
      def initialize(cartridge:, link: Serial::NothingConnected.new, shades: Dmg::GREY_SHADES)
        @bus = Bus.new(mapper: Mappers.build(cartridge))
        @interrupts = InterruptController.new(requested: Dmg::INTERRUPTS_REQUESTED_AFTER_BOOT)
        @system_counter = SystemCounter.new(clock: @bus, start: Dmg::SYSTEM_COUNTER_AFTER_BOOT)
        @timer = Timer.new(clock: @bus, system_counter: @system_counter, interrupts: @interrupts)
        @serial = Serial.new(clock: @bus, system_counter: @system_counter, interrupts: @interrupts, link:)
        @ppu = Ppu.new(
          clock: @bus,
          interrupts: @interrupts,
          position: Dmg::PICTURE_POSITION_AFTER_BOOT,
          registers: Dmg::PICTURE_REGISTERS_AFTER_BOOT,
          shades:
        )
        registers = Dmg.registers_after_boot(cartridge.header)
        @cpu = Cpu.new(bus: @bus, interrupts: @interrupts, registers:)
        connect_devices
        connect_picture
        @ppu.video_memory.load(Dmg::BootLogo.video_bytes(cartridge.rom))
        connect_oam_dma
      end

      # Runs one instruction, or one machine cycle of a CPU at rest.
      def step
        @cpu.step
        dot = next_look_at_interrupts
        @interrupts.catch_up_devices(dot) if dot >= @interrupts.next_deadline
      end

      # Runs until a frame ends, which is when VBlank starts, and to the end of the instruction that was running. With the
      # LCD off there is no VBlank, and a frame ends when the time of one has passed.
      def run_frame
        frames = @ppu.frames
        step_or_rest while @ppu.frames == frames
      end

      # The picture of the last frame that ended: 160 × 144 colours of 15 bits, row by row. It is valid until the next
      # frame ends (docs/architecture.md, Frame buffer contract).
      def frame_buffer = @ppu.frame_buffer

      private

      def connect_devices
        @bus.connect(InterruptController::ADDRESSES, @interrupts)
        @bus.connect(SystemCounter::ADDRESSES, @system_counter)
        @bus.connect(Timer::ADDRESSES, @timer)
        @bus.connect(Serial::ADDRESSES, @serial)
        @system_counter.attach(@timer)
        @system_counter.attach(@serial)
        @interrupts.attach(@timer)
        @interrupts.attach(@serial)
      end

      def connect_picture
        @bus.connect(Ppu::ADDRESSES, @ppu)
        @bus.connect_picture_memories(video_memory: @ppu.video_memory, object_memory: @ppu.object_memory)
        @interrupts.attach(@ppu)
      end

      def connect_oam_dma
        oam_dma = OamDma.new(bus: @bus, object_memory: @ppu.object_memory, page: Dmg::OAM_DMA_PAGE_AFTER_BOOT)

        @bus.connect(OamDma::ADDRESSES, oam_dma)
      end

      # A CPU that runs looks at the interrupts at the end of the machine cycle that fetches the next instruction, and
      # gives that instruction up if there is one. So the devices tell now what they will request until then. No program
      # can see it too early, because the first access of an instruction comes after its fetch. A CPU at rest fetches
      # nothing. (docs/architecture.md, Clock model)
      def next_look_at_interrupts
        @bus.elapsed_dots + (@cpu.running? ? Bus::DOTS_PER_MACHINE_CYCLE : DOTS_UNTIL_LOOK_AT_REST)
      end

      # A CPU at rest does nothing until a device interrupts it, so the time goes straight to when one will.
      def step_or_rest
        return step if @cpu.running? || @interrupts.pending != 0

        @bus.idle_until(@interrupts.next_deadline - DOTS_UNTIL_LOOK_AT_REST)
        @interrupts.catch_up_devices(next_look_at_interrupts)
      end
    end
  end
end

# frozen_string_literal: true

module Ruby
  module Gbc
    # The whole machine: builds its parts for a cartridge, connects them, and runs them together. The CPU makes the time
    # pass, and the devices catch up with it (docs/architecture.md, Clock model).
    class Console
      # https://gbdev.io/pandocs/Rendering.html
      DOTS_PER_FRAME = 70_224

      attr_reader :bus, :cpu, :interrupts

      # `link` is what is at the other end of the cable of the serial port.
      def initialize(cartridge:, link: Serial::NothingConnected.new)
        @bus = Bus.new(mapper: Mappers.build(cartridge))
        @interrupts = InterruptController.new(requested: Dmg::INTERRUPTS_REQUESTED_AFTER_BOOT)
        @serial = Serial.new(clock: @bus, interrupts: @interrupts, link:)
        registers = Dmg.registers_after_boot(cartridge.header)
        @cpu = Cpu.new(bus: @bus, interrupts: @interrupts, registers:)
        @frame_end = 0
        connect_devices
      end

      # Runs one instruction, or one machine cycle of a CPU at rest.
      def step
        @cpu.step
        @serial.catch_up
      end

      # Runs for the time of one frame. The last instruction may go past the end, and the next frame is shorter by that.
      def run_frame
        @frame_end += DOTS_PER_FRAME
        step_or_rest while @bus.elapsed_dots < @frame_end
      end

      private

      def connect_devices
        @bus.connect(InterruptController::ADDRESSES, @interrupts)
        @bus.connect(Serial::ADDRESSES, @serial)
        @interrupts.attach(@serial)
      end

      # A CPU at rest does nothing until a device interrupts it, so the time goes straight to when one will.
      def step_or_rest
        return step if @cpu.running? || @interrupts.pending != 0

        @bus.idle_until([@serial.deadline, @frame_end].min)
        @serial.catch_up
      end
    end
  end
end

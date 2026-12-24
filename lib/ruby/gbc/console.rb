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
        @system_counter = SystemCounter.new(clock: @bus, start: Dmg::SYSTEM_COUNTER_AFTER_BOOT)
        @timer = Timer.new(clock: @bus, system_counter: @system_counter, interrupts: @interrupts)
        @serial = Serial.new(clock: @bus, system_counter: @system_counter, interrupts: @interrupts, link:)
        registers = Dmg.registers_after_boot(cartridge.header)
        @cpu = Cpu.new(bus: @bus, interrupts: @interrupts, registers:)
        @frame_end = 0
        connect_devices
      end

      # Runs one instruction, or one machine cycle of a CPU at rest.
      def step
        @cpu.step
        catch_up_devices(next_look_at_interrupts)
      end

      # Runs for the time of one frame. The last instruction may go past the end, and the next frame is shorter by that.
      def run_frame
        @frame_end += DOTS_PER_FRAME
        step_or_rest while @bus.elapsed_dots < @frame_end
      end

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

      # The devices that may have an interrupt to request by some dot.
      def catch_up_devices(dot)
        @timer.catch_up(dot)
        @serial.catch_up(dot)
      end

      # A CPU that runs looks at the interrupts at the end of the machine cycle that fetches the next instruction, and
      # gives that instruction up if there is one. So the devices tell now what they will request until then. No program
      # can see it too early, because the first access of an instruction comes after its fetch. A CPU at rest fetches
      # nothing. (docs/architecture.md, Clock model)
      def next_look_at_interrupts
        return @bus.elapsed_dots unless @cpu.running?

        @bus.elapsed_dots + Bus::DOTS_PER_MACHINE_CYCLE
      end

      # A CPU at rest does nothing until a device interrupts it, so the time goes straight to when one will.
      def step_or_rest
        return step if @cpu.running? || @interrupts.pending != 0

        @bus.idle_until([@timer.deadline, @serial.deadline, @frame_end].min)
        catch_up_devices(@bus.elapsed_dots)
      end
    end
  end
end

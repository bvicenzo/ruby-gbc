# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # The register SPD, and the change of speed that a program prepares there and makes with `STOP`
      # (https://gbdev.io/pandocs/CGB_Registers.html#ff4d--spd-cgb-mode-only-prepare-speed-switch). At double speed a
      # machine cycle has 2 dots. The picture and the sound go on as before, and what follows the CPU doubles with it.
      #
      # After the change the CPU is at rest for a while. That page says that it is for 2050 machine cycles, in which DIV
      # does not count. The chart of https://gbdev.io/pandocs/Reducing_Power_Consumption.html says what is here, and the
      # ROMs agree with it (plans/28-double-speed.md, decision 3).
      class SpeedSwitch
        ARMED = Bits::BIT_0
        DOUBLE = Bits::BIT_7
        UNUSED_BITS = 0b0111_1110

        # About $20000 T-cycles, of which a machine cycle has 4 at any speed.
        MACHINE_CYCLES_OF_PAUSE = 0x20000 / 4

        # The dots that pass until the CPU has its new speed. No document has them: with these numbers, and with no
        # others, AGE's `spsw-mode0`, verified on the console, passes, with Gambatte's `lcd_offset` and `speedchange`
        # (https://github.com/c-sp/age-test-roms, https://github.com/pokemon-speedrunning/gambatte-core).
        DOTS_OF_CHANGE_TO_DOUBLE = 4
        DOTS_OF_CHANGE_TO_NORMAL = 1

        # When the pause ends, in dots of the clock.
        attr_reader :deadline

        # `followers` are told when the speed changes, in order. They answer `speed_changed(double:)`. `picture` is what
        # the pause does to the screen.
        def initialize(bus:, system_counter:, interrupts:, followers:, picture:)
          @bus = bus
          @system_counter = system_counter
          @interrupts = interrupts
          @followers = [bus, *followers].freeze
          @picture = picture
          @armed = false
          @double = false
          @deadline = NEVER
          @pausing = false
          @pause_over = false
          interrupts.attach(self)
        end

        def read(_address)
          UNUSED_BITS | (@armed ? ARMED : 0) | (@double ? DOUBLE : 0) # glossary: bits-on
        end

        def write(_address, value)
          @armed = value.anybits?(ARMED)
        end

        # Whether the next `STOP` changes the speed.
        def armed? = @armed

        def double? = @double

        # Whether a CPU at rest may go on, because its pause ended.
        def pause_over? = @pause_over

        def change(pause:)
          @armed = false
          @double = !@double
          @system_counter.change_speed(double: @double) do
            @bus.skip(@double ? DOTS_OF_CHANGE_TO_DOUBLE : DOTS_OF_CHANGE_TO_NORMAL)
          end
          @followers.each { |follower| follower.speed_changed(double: @double) }
          start_pause if pause
        end

        # Something wakes the CPU up: the end of the pause, or an interrupt that came before. It may also have been in a
        # HALT, with no pause.
        def end_pause
          return unless @pausing

          @pausing = @pause_over = false
          move_deadline(NEVER)
          @picture.go_on(@bus.elapsed_dots)
        end

        def catch_up(dot = @bus.elapsed_dots)
          return if dot < @deadline

          @pause_over = true
          move_deadline(NEVER)
        end

        private

        def start_pause
          @pausing = true
          now = @bus.elapsed_dots
          pause_end = now + (MACHINE_CYCLES_OF_PAUSE * @bus.dots_per_machine_cycle)
          @picture.pause(now, pause_end)
          move_deadline(pause_end)
        end

        def move_deadline(dot)
          @deadline = dot
          @interrupts.deadline_changed
        end
      end
    end
  end
end

# frozen_string_literal: true

module Ruby
  module Gbc
    class Apu
      # The first channel: a pulse whose pitch can slide by itself
      # (https://gbdev.io/pandocs/Audio_details.html#pulse-channel-with-sweep-ch1).
      class SweptPulse < Pulse
        SWEEP = 0

        def write(register, value, dot)
          return super unless register == SWEEP

          @sweep.write(value, @period, dot) { |period| slide(period, dot) }
          turn_off(dot) if @sweep.overflowed?
        end

        # The sequencer is heard a machine cycle after its step, as programs are.
        def tick_sweep(dot)
          @sweep.tick(@period, dot - @sequencer.delay) { |period| slide(period, dot) }
        end

        # Plays until a dot, and lets the sweep see its sum on the way.
        def run(dot)
          while @sweep.check_dot <= dot
            check_dot = @sweep.check_dot
            super(check_dot)
            @sweep.check(@period)
            turn_off(check_dot) if @sweep.overflowed?
          end
          super
        end

        private

        def reset
          super
          @sweep = new_sweep
        end

        def new_sweep = Sweep.new(sequencer: @sequencer)

        def slide(period, _dot) = change_period(period)

        def trigger(dot)
          after_silence = !@on
          super
          @sweep.trigger(@period, dot, after_silence:)
        end
      end
    end
  end
end

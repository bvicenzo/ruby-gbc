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

          @sweep.write(value)
          turn_off(dot) if @sweep.overflowed?
        end

        def tick_sweep(dot)
          change_period(@sweep.period) if @sweep.tick
          turn_off(dot) if @sweep.overflowed?
        end

        private

        def reset
          super
          @sweep = Sweep.new
        end

        def trigger(dot)
          super
          @sweep.trigger(@period, before_tick: @sequencer.before_sweep_tick?(dot))
          turn_off(dot) if @sweep.overflowed?
        end
      end
    end
  end
end

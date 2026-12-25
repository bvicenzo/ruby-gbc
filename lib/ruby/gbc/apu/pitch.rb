# frozen_string_literal: true

module Ruby
  module Gbc
    class Apu
      # What the channels that play a melody have in common: a period, which says how long a step of the wave lasts
      # (https://gbdev.io/pandocs/Audio_Registers.html#ff13--aud1low-channel-1-period-low-write-only). It has 11 bits,
      # the low 8 in a register and the other 3 in the next, and counts up from there to 2048.
      module Pitch
        PERIOD_LOW = 3
        PERIOD_HIGH_MASK = 0b0111
        PERIOD_END = 2048

        private

        def write_period_low(value)
          change_period((@period & ~Bits::BYTE_MASK) | value) # glossary: replace-bits
        end

        def write_period_high(value)
          change_period(((value & PERIOD_HIGH_MASK) << 8) | (@period & Bits::BYTE_MASK)) # glossary: combine-bytes
        end

        # The high part of the period shares its register with the trigger.
        def write_control(value, dot)
          write_period_high(value)
          super
        end

        def change_period(period)
          @period = period
          @dots_per_step = (PERIOD_END - period) * self.class::DOTS_PER_UNIT
        end
      end
    end
  end
end

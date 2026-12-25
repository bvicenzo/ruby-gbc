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

        def write_period_low(value, dot)
          change_period((@period & ~Bits::BYTE_MASK) | value, dot) # glossary: replace-bits
        end

        def write_period_high(value, dot)
          high_byte = value & PERIOD_HIGH_MASK # glossary: low-bits
          change_period((high_byte << 8) | (@period & Bits::BYTE_MASK), dot) # glossary: combine-bytes
        end

        # The high part of the period shares its register with the trigger.
        def write_control(value, dot)
          write_period_high(value, dot)
          super
        end

        # The step that plays goes on as it was. On the Color, what happens depends on the dot.
        def change_period(period, _dot)
          @period = period
          @dots_per_step = (PERIOD_END - period) * self.class::DOTS_PER_UNIT
        end
      end
    end
  end
end

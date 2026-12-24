# frozen_string_literal: true

module Ruby
  module Gbc
    class Cpu
      # The instructions that look at one bit of a byte or change it (https://rgbds.gbdev.io/docs/gbz80.7). The bit comes
      # as a mask, such as `Bits::BIT_3`.
      module SingleBits
        private

        # BIT. The zero flag tells whether the bit is off, and the carry flag is left alone.
        def test_bit(byte, mask)
          @flags.zero = (byte & mask) == 0 # glossary: flag-clear
          @flags.subtraction = false
          @flags.half_carry = true
        end

        # RES. No flag changes.
        def reset_bit(byte, mask)
          (byte | mask) ^ mask # glossary: bits-off
        end

        # SET. No flag changes.
        def set_bit(byte, mask)
          byte | mask # glossary: bits-on
        end
      end
    end
  end
end

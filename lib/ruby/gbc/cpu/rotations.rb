# frozen_string_literal: true

module Ruby
  module Gbc
    class Cpu
      # The instructions that move every bit of a byte one place to a side, and SWAP, which exchanges its halves
      # (https://rgbds.gbdev.io/docs/gbz80.7). The bit that falls out always goes to the carry flag. In a circular rotate
      # it also comes back in at the other end, in a plain rotate what comes in is the old carry, and in a shift neither.
      module Rotations
        private

        def rotate_left_circular(byte)
          highest_bit = byte >> Bits::HIGHEST_BIT_POSITION # glossary: outer-bit
          note_rotation(((byte << 1) & Bits::BYTE_MASK) | highest_bit, highest_bit) # glossary: move-bits
        end

        def rotate_right_circular(byte)
          lowest_bit = byte & Bits::BIT_0 # glossary: outer-bit
          note_rotation((byte >> 1) | (lowest_bit << Bits::HIGHEST_BIT_POSITION), lowest_bit) # glossary: move-bits
        end

        def rotate_left(byte)
          highest_bit = byte >> Bits::HIGHEST_BIT_POSITION # glossary: outer-bit
          note_rotation(((byte << 1) & Bits::BYTE_MASK) | carry_as_number, highest_bit) # glossary: move-bits
        end

        def rotate_right(byte)
          lowest_bit = byte & Bits::BIT_0 # glossary: outer-bit
          note_rotation((byte >> 1) | (carry_as_number << Bits::HIGHEST_BIT_POSITION), lowest_bit) # glossary: move-bits
        end

        def shift_left(byte)
          highest_bit = byte >> Bits::HIGHEST_BIT_POSITION # glossary: outer-bit
          note_rotation((byte << 1) & Bits::BYTE_MASK, highest_bit) # glossary: move-bits
        end

        # SRL, in which a zero comes in.
        def shift_right(byte)
          note_rotation(byte >> 1, byte & Bits::BIT_0) # glossary: move-bits, outer-bit
        end

        # SRA, which halves a number with a sign: the highest bit is the sign, and stays.
        def shift_right_keeping_sign(byte)
          note_rotation((byte >> 1) | (byte & Bits::SIGN_BIT), byte & Bits::BIT_0) # glossary: move-bits, outer-bit
        end

        # Nothing falls out, so the carry flag goes off.
        def swap_nibbles(byte)
          low_half_moved_up = (byte << Bits::NIBBLE_WIDTH) & Bits::BYTE_MASK # glossary: swap-nibbles
          note_rotation(low_half_moved_up | (byte >> Bits::NIBBLE_WIDTH), 0) # glossary: swap-nibbles
        end

        # Sets the flags of a byte whose bits have moved, and gives it back.
        def note_rotation(moved_byte, outer_bit)
          @flags.zero = moved_byte.zero?
          @flags.subtraction = false
          @flags.half_carry = false
          @flags.carry = outer_bit == 1

          moved_byte
        end

        # RLCA, RRCA, RLA and RRA turn the zero flag off, whatever the result. The same rotates of the $CB table do not.
        def keep_rotated_accumulator(rotated_byte)
          @accumulator = rotated_byte
          @flags.zero = false
        end
      end
    end
  end
end

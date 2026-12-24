# frozen_string_literal: true

module Ruby
  module Gbc
    class Cpu
      # The instructions that move every bit of a byte one place to a side (https://rgbds.gbdev.io/docs/gbz80.7). The bit
      # that falls out always goes to the carry flag. In a circular rotate it also comes back in at the other end, and in
      # a plain one what comes in is the old carry.
      module Rotations
        private

        def rotate_left_circular(byte)
          highest_bit = byte >> 7 # glossary: outer-bit
          note_rotation(((byte << 1) & Bits::BYTE_MASK) | highest_bit, highest_bit) # glossary: move-bits
        end

        def rotate_right_circular(byte)
          lowest_bit = byte & Bits::BIT_0 # glossary: outer-bit
          note_rotation((byte >> 1) | (lowest_bit << 7), lowest_bit) # glossary: move-bits
        end

        def rotate_left(byte)
          note_rotation(((byte << 1) & Bits::BYTE_MASK) | carry_as_number, byte >> 7) # glossary: move-bits, outer-bit
        end

        def rotate_right(byte)
          note_rotation((byte >> 1) | (carry_as_number << 7), byte & Bits::BIT_0) # glossary: move-bits, outer-bit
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

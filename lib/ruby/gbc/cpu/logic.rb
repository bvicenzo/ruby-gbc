# frozen_string_literal: true

module Ruby
  module Gbc
    class Cpu
      # The operations that work on each bit by itself, and those that only change the carry flag
      # (https://rgbds.gbdev.io/docs/gbz80.7).
      module Logic
        private

        # AND turns the half-carry flag on, though nothing carries.
        def and_with(operand)
          @accumulator &= operand # glossary: bitwise-logic
          @flags.zero = @accumulator.zero?
          @flags.subtraction = false
          @flags.half_carry = true
          @flags.carry = false
        end

        def or_with(operand)
          @accumulator |= operand # glossary: bitwise-logic
          note_zero_and_clear_the_others
        end

        def exclusive_or_with(operand)
          @accumulator ^= operand # glossary: bitwise-logic
          note_zero_and_clear_the_others
        end

        # What OR and XOR leave in the flags.
        def note_zero_and_clear_the_others
          @flags.zero = @accumulator.zero?
          @flags.subtraction = false
          @flags.half_carry = false
          @flags.carry = false
        end

        # The zero and the carry flags are left alone.
        def complement_accumulator
          @accumulator ^= Bits::BYTE_MASK # glossary: flip-bits
          @flags.subtraction = true
          @flags.half_carry = true
        end

        # The zero flag is left alone.
        def set_carry_flag = replace_carry_flag(true)

        # The zero flag is left alone.
        def complement_carry_flag = replace_carry_flag(!@flags.carry?)

        def replace_carry_flag(carry)
          @flags.subtraction = false
          @flags.half_carry = false
          @flags.carry = carry
        end
      end
    end
  end
end

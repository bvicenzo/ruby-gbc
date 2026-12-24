# frozen_string_literal: true

module Ruby
  module Gbc
    class Cpu
      # Sums, subtractions and comparisons, and the flags that each one leaves (https://rgbds.gbdev.io/docs/gbz80.7).
      module Arithmetic
        # DAA adds these to a digit that went past 9, or takes them from one that borrowed: a digit takes 4 bits, which
        # count to 16 and not to 10, so 6 are left over.
        LOW_DIGIT_CORRECTION = 0x06
        HIGH_DIGIT_CORRECTION = 0x60
        HIGHEST_DIGIT = 9
        # The largest number of two decimal digits, with a digit in each half of the byte.
        HIGHEST_TWO_DIGITS = 0x99

        private

        def add(operand) = add_to_accumulator(operand, 0)

        def add_with_carry(operand) = add_to_accumulator(operand, carry_as_number)

        def subtract(operand)
          @accumulator = subtract_from_accumulator(operand, 0)
        end

        def subtract_with_carry(operand)
          @accumulator = subtract_from_accumulator(operand, carry_as_number)
        end

        # A subtraction of which only the flags are kept.
        def compare(operand) = subtract_from_accumulator(operand, 0)

        def carry_as_number = @flags.carry? ? 1 : 0

        def add_to_accumulator(operand, carry)
          sum = @accumulator + operand + carry
          @flags.subtraction = false
          @flags.half_carry = ((@accumulator ^ operand ^ sum) & Bits::HALF_CARRY_BIT) != 0 # glossary: half-carry
          @flags.carry = sum > Bits::BYTE_MASK
          @accumulator = sum & Bits::BYTE_MASK # glossary: wrap-to-byte
          @flags.zero = @accumulator.zero?
        end

        # Gives the difference and sets its flags, but leaves the accumulator to the instruction.
        def subtract_from_accumulator(operand, borrow)
          difference = (@accumulator - operand - borrow) & Bits::BYTE_MASK # glossary: wrap-to-byte
          @flags.zero = difference.zero?
          @flags.subtraction = true
          @flags.half_carry = ((@accumulator ^ operand ^ difference) & Bits::HALF_CARRY_BIT) != 0 # glossary: half-carry
          @flags.carry = operand + borrow > @accumulator

          difference
        end

        # Adding 1 changes bit 4 only through a carry, so the half-carry needs no operand. The carry flag is left alone.
        def increment(byte)
          incremented = (byte + 1) & Bits::BYTE_MASK # glossary: wrap-to-byte
          @flags.zero = incremented.zero?
          @flags.subtraction = false
          @flags.half_carry = ((byte ^ incremented) & Bits::HALF_CARRY_BIT) != 0 # glossary: half-carry

          incremented
        end

        # The same as `increment`, downwards.
        def decrement(byte)
          decremented = (byte - 1) & Bits::BYTE_MASK # glossary: wrap-to-byte
          @flags.zero = decremented.zero?
          @flags.subtraction = true
          @flags.half_carry = ((byte ^ decremented) & Bits::HALF_CARRY_BIT) != 0 # glossary: half-carry

          decremented
        end

        # DAA. The flags tell which operation gave the number in the accumulator, and which of its digits overflowed.
        def decimal_adjust
          @flags.subtraction? ? correct_digits_of_difference : correct_digits_of_sum
          @flags.zero = @accumulator.zero?
          @flags.half_carry = false
        end

        def correct_digits_of_sum
          low_digit = @accumulator & Bits::LOW_NIBBLE_MASK # glossary: low-nibble
          correction = @flags.half_carry? || low_digit > HIGHEST_DIGIT ? LOW_DIGIT_CORRECTION : 0
          if @flags.carry? || @accumulator > HIGHEST_TWO_DIGITS
            correction += HIGH_DIGIT_CORRECTION
            @flags.carry = true
          end

          @accumulator = (@accumulator + correction) & Bits::BYTE_MASK # glossary: wrap-to-byte
        end

        # A digit above 9 that did not borrow is left as it is, and the carry flag too.
        def correct_digits_of_difference
          correction = @flags.half_carry? ? LOW_DIGIT_CORRECTION : 0
          correction += HIGH_DIGIT_CORRECTION if @flags.carry?

          @accumulator = (@accumulator - correction) & Bits::BYTE_MASK # glossary: wrap-to-byte
        end

        # The pairs count without touching any flag. The machine cycle with no access is the one in which they do it.
        def increment_bc
          @bus.idle
          load_bc((address_in_bc + 1) & Bits::WORD_MASK) # glossary: wrap-to-word
        end

        def increment_de
          @bus.idle
          load_de((address_in_de + 1) & Bits::WORD_MASK) # glossary: wrap-to-word
        end

        def increment_hl
          @bus.idle
          load_hl((address_in_hl + 1) & Bits::WORD_MASK) # glossary: wrap-to-word
        end

        def increment_stack_pointer
          @bus.idle
          @stack_pointer = (@stack_pointer + 1) & Bits::WORD_MASK # glossary: wrap-to-word
        end

        def decrement_bc
          @bus.idle
          load_bc((address_in_bc - 1) & Bits::WORD_MASK) # glossary: wrap-to-word
        end

        def decrement_de
          @bus.idle
          load_de((address_in_de - 1) & Bits::WORD_MASK) # glossary: wrap-to-word
        end

        def decrement_hl
          @bus.idle
          load_hl((address_in_hl - 1) & Bits::WORD_MASK) # glossary: wrap-to-word
        end

        def decrement_stack_pointer
          @bus.idle
          @stack_pointer = (@stack_pointer - 1) & Bits::WORD_MASK # glossary: wrap-to-word
        end

        # The hardware adds the low bytes and then the high ones, so the half-carry and the carry are those of the high
        # byte (https://gekkio.fi/files/gb-docs/gbctr.pdf, 7.5, "ADD HL, rr"). The zero flag is left alone.
        def add_to_hl(operand)
          @bus.idle
          augend = address_in_hl
          sum = augend + operand
          @flags.subtraction = false
          @flags.half_carry = ((augend ^ operand ^ sum) & Bits::WORD_HALF_CARRY_BIT) != 0 # glossary: half-carry
          @flags.carry = sum > Bits::WORD_MASK
          load_hl(sum & Bits::WORD_MASK) # glossary: wrap-to-word
        end

        def add_to_stack_pointer
          offset = fetch_byte
          @bus.idle
          @bus.idle
          @stack_pointer = adjusted_stack_pointer(offset)
        end

        # The stack pointer plus a byte with a sign, for an instruction to put in a register, and the flags of that sum.
        # The half-carry and the carry are those of the low byte plus the operand, as if neither had a sign. The zero flag
        # goes off even when the result is zero.
        def adjusted_stack_pointer(offset)
          low_sum = (@stack_pointer & Bits::BYTE_MASK) + offset # glossary: low-byte
          @flags.zero = false
          @flags.subtraction = false
          @flags.half_carry = ((@stack_pointer ^ offset ^ low_sum) & Bits::HALF_CARRY_BIT) != 0 # glossary: half-carry
          @flags.carry = low_sum > Bits::BYTE_MASK
          signed_offset = (offset ^ Bits::SIGN_BIT) - Bits::SIGN_BIT # glossary: signed-byte

          (@stack_pointer + signed_offset) & Bits::WORD_MASK # glossary: wrap-to-word
        end
      end
    end
  end
end

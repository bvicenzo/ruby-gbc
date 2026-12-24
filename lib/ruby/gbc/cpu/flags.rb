# frozen_string_literal: true

module Ruby
  module Gbc
    class Cpu
      # The four notes that the CPU keeps about its last results, the upper half of the register F
      # (https://gbdev.io/pandocs/CPU_Registers_and_Flags.html). Instructions read and turn them on and off one by one,
      # far more often than they need F, so each is a boolean and the byte is only composed when an instruction stores it
      # (docs/architecture.md, decision 4).
      class Flags
        # The result was zero.
        ZERO_FLAG = 0b1000_0000
        # The last operation was a subtraction. Pan Docs calls it N.
        SUBTRACTION_FLAG = 0b0100_0000
        # An addition carried from the lower 4 bits into the upper ones, or a subtraction borrowed from the upper ones.
        # Pan Docs calls it H.
        HALF_CARRY_FLAG = 0b0010_0000
        # The result did not fit.
        CARRY_FLAG = 0b0001_0000

        attr_writer :zero, :subtraction, :half_carry, :carry

        # The flags as a byte gives them, or all off.
        def initialize(byte = 0)
          restore(byte)
        end

        def zero? = @zero

        def subtraction? = @subtraction

        def half_carry? = @half_carry

        def carry? = @carry

        # The register F. Its low 4 bits do not exist, and are always 0.
        def to_byte
          (@zero ? ZERO_FLAG : 0) | # glossary: join-flags
            (@subtraction ? SUBTRACTION_FLAG : 0) | # glossary: join-flags
            (@half_carry ? HALF_CARRY_FLAG : 0) | # glossary: join-flags
            (@carry ? CARRY_FLAG : 0)
        end

        # Turns each flag on or off as its bit in the byte says. The low 4 bits are lost.
        def restore(byte)
          @zero = (byte & ZERO_FLAG) != 0 # glossary: flag-set
          @subtraction = (byte & SUBTRACTION_FLAG) != 0 # glossary: flag-set
          @half_carry = (byte & HALF_CARRY_FLAG) != 0 # glossary: flag-set
          @carry = (byte & CARRY_FLAG) != 0 # glossary: flag-set
        end
      end
    end
  end
end

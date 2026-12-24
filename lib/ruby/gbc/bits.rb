# frozen_string_literal: true

module Ruby
  module Gbc
    # Bit arithmetic with names that say its intent, for code off the hot paths. Hot paths write the same operations
    # inline, with the tag of their entry in docs/GLOSSARY.md, Bit operations.
    module Bits
      BYTE_MASK = 0xFF
      WORD_MASK = 0xFFFF
      # Half a byte, in bits.
      NIBBLE_WIDTH = 4
      LOW_NIBBLE_MASK = 0x0F
      # The lowest bit of a byte.
      BIT_0 = 0b0000_0001
      # The highest bit of a byte, which is its sign when it has one.
      SIGN_BIT = 0b1000_0000
      # Where a carry out of the low 4 bits arrives.
      HALF_CARRY_BIT = 0b0001_0000
      # The same place in the high byte of a 16-bit number.
      WORD_HALF_CARRY_BIT = HALF_CARRY_BIT << 8

      # What an 8-bit register holds after the value is put in it: $100 becomes $00, and -1 becomes $FF.
      def self.wrap_to_byte(value) = value & BYTE_MASK

      # The same for a 16-bit register or an address: $10000 becomes $0000, and -1 becomes $FFFF.
      def self.wrap_to_word(value) = value & WORD_MASK
    end
  end
end

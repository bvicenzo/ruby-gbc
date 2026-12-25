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
      # Each bit of a byte alone, from the lowest to the highest.
      BIT_0 = 0b0000_0001
      BIT_1 = 0b0000_0010
      BIT_2 = 0b0000_0100
      BIT_3 = 0b0000_1000
      BIT_4 = 0b0001_0000
      BIT_5 = 0b0010_0000
      BIT_6 = 0b0100_0000
      BIT_7 = 0b1000_0000
      # How many places the highest bit of a byte is above the lowest.
      HIGHEST_BIT_POSITION = 7
      # The highest bit of a byte, which is its sign when it has one.
      SIGN_BIT = BIT_7
      # Where a carry out of the low 4 bits arrives.
      HALF_CARRY_BIT = 0b0001_0000
      # The same place in the high byte of a 16-bit number.
      WORD_HALF_CARRY_BIT = HALF_CARRY_BIT << 8

      # What an 8-bit register holds after the value is put in it: $100 becomes $00, and -1 becomes $FF.
      def self.wrap_to_byte(value) = value & BYTE_MASK

      # The same for a 16-bit register or an address: $10000 becomes $0000, and -1 becomes $FFFF.
      def self.wrap_to_word(value) = value & WORD_MASK

      # A byte from its halves, as the hexadecimal digits $A and $B make $AB.
      def self.combine_nibbles(low:, high:) = (high << NIBBLE_WIDTH) | low

      # The number that is kept in some bits in the middle of another: `width` bits, from the bit `position` on.
      def self.bit_field(value, position:, width:) = (value >> position) & ((1 << width) - 1)

      # The bits of the mask stay, and the others go off.
      def self.keep_bits(value, mask) = value & mask

      # The bits of the mask become those of the part, which is already in its place, and the others stay.
      def self.replace_bits(value, mask, part) = (value & ~mask) | part
    end
  end
end

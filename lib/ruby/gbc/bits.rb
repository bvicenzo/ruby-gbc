# frozen_string_literal: true

module Ruby
  module Gbc
    # Bit arithmetic with names that say its intent, for code off the hot paths. Hot paths write the same operations
    # inline, with the tag of their entry in docs/GLOSSARY.md, Bit operations.
    module Bits
      BYTE_MASK = 0xFF

      # What an 8-bit register holds after the value is put in it: $100 becomes $00, and -1 becomes $FF.
      def self.wrap_to_byte(value) = value & BYTE_MASK
    end
  end
end

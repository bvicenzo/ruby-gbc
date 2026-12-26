# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Screens
        # Darkens the picture of a game, so that the menu over it is easy to read.
        module Shade
          # The colours have 5 bits of red, 5 of green and 5 of blue (docs/architecture.md, Frame buffer contract). To
          # move them one bit to the right halves all three, and the lowest bit of each falls into the next, or out.
          FALLEN_BITS = 0b10000_10000_10000

          # A new picture.
          def self.darken(picture) = picture.map { |colour| Bits.replace_bits(colour >> 1, FALLEN_BITS, 0) }
        end
      end
    end
  end
end

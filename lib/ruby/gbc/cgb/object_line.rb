# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # The pixels of the objects of a line, in CGB mode. Among them, the one that is first in OAM is in front, wherever
      # it is on the screen (https://gbdev.io/pandocs/OAM.html#drawing-priority).
      class ObjectLine < Ppu::ObjectLine
        # https://gbdev.io/pandocs/OAM.html#byte-3--attributesflags
        ATTRIBUTES_PALETTE_MASK = 0b111

        # A pixel is the colour number in the 2 lowest bits, 0 where there is no object, and above it the palette. So
        # the 5 of them are the place of the colour among the 32 of the objects. The next bit is on if the background
        # goes over the pixel. The address of the object in OAM is above that, so of two pixels the lowest number is of
        # the object in front.
        COLOUR_MASK = 0b1_1111
        BEHIND = 0b10_0000
        ADDRESS_SHIFT = 6

        # Lays the 8 pixels of an object, whose address in OAM is the last value.
        def lay(column, colour_numbers, attributes, address)
          use_blocks(column)

          palette = (attributes & ATTRIBUTES_PALETTE_MASK) << PALETTE_SHIFT # glossary: move-bits
          address_bits = address << ADDRESS_SHIFT # glossary: move-bits
          behind = (attributes & BEHIND_BACKGROUND) == 0 ? 0 : BEHIND # glossary: flag-clear
          flipped = (attributes & SIDE_TO_SIDE) != 0 # glossary: flag-set
          lay_pixels(column, colour_numbers, flipped, address_bits + behind + palette)
        end

        private

        # The last pixel of the tile is in the lowest bits.
        def lay_pixels(column, colour_numbers, flipped, what_is_above)
          place = flipped ? column : column + WIDTH - 1
          step = flipped ? 1 : -1

          while colour_numbers != 0
            colour_number = colour_numbers & Ppu::BackgroundFetcher::PIXEL_MASK # glossary: low-bits
            if colour_number != 0
              pixel = what_is_above + colour_number
              there = @pixels[place]
              @pixels[place] = pixel if there.zero? || pixel < there
            end
            colour_numbers >>= Ppu::BackgroundFetcher::BITS_PER_PIXEL # glossary: move-bits
            place += step
          end
        end
      end
    end
  end
end

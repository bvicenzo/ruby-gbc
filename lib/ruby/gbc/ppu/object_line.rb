# frozen_string_literal: true

module Ruby
  module Gbc
    class Ppu
      # The pixels of the objects of one line, laid over each other (https://gbdev.io/pandocs/OAM.html). The mixer puts
      # them over the background.
      #
      # Who is in front is decided among the objects alone. A pixel that has to stay behind the background still hides
      # those of the other objects (https://gbdev.io/pandocs/OAM.html#interaction-with-bg-over-obj-flag).
      class ObjectLine
        # https://gbdev.io/pandocs/OAM.html#byte-3--attributesflags
        BEHIND_BACKGROUND = Bits::BIT_7
        SIDE_TO_SIDE = Bits::BIT_5

        # A pixel is the colour number in the 2 lowest bits, 0 where there is no object, and above it the palette. So
        # the 3 of them are the place of the colour in `Picture#object_colours`. The next bit is on if the background
        # goes over the pixel.
        COLOUR_MASK = 0b111
        BEHIND = 0b1000
        # The palette is the bit 4 of the attributes, and goes to the bit 2.
        PALETTE_SHIFT = 2
        PALETTE_MASK = 0b100

        # X has the column plus 8, so an object with a lower X is partly out of the screen.
        COLUMNS_BEFORE_SCREEN = 8
        # From this X on, nothing of an object is on the screen.
        PAST_SCREEN = Picture::WIDTH + COLUMNS_BEFORE_SCREEN

        WIDTH = BackgroundFetcher::TILE_WIDTH
        # To know which columns have an object it is enough to know it for each 8 of them.
        BLOCK_SHIFT = 3
        LAST_IN_BLOCK = WIDTH - 1

        # One for each X. It is always the same list, so that the mixer can keep it.
        attr_reader :pixels

        def initialize
          @pixels = Array.new(PAST_SCREEN + WIDTH, 0)
          @used_blocks = Array.new(@pixels.size >> BLOCK_SHIFT, false)
          @empty = true
        end

        def empty? = @empty

        # Whether no object is in the 8 columns of the screen that start at this one. It may say no when one is only
        # near.
        def free?(column)
          pixel = column + COLUMNS_BEFORE_SCREEN

          !@used_blocks[pixel >> BLOCK_SHIFT] && # glossary: block-number
            !@used_blocks[(pixel + LAST_IN_BLOCK) >> BLOCK_SHIFT] # glossary: block-number
        end

        def clear
          return if @empty

          @pixels.fill(0)
          @used_blocks.fill(false)
          @empty = true
        end

        # Lays the 8 pixels of an object under those that are already there. They come with 2 bits for each colour
        # number, as `BackgroundFetcher#row` has them. `column` is the X, up to 167.
        def lay(column, colour_numbers, attributes)
          use_blocks(column)

          palette_and_priority = (attributes >> PALETTE_SHIFT) & PALETTE_MASK # glossary: bit-field
          palette_and_priority |= BEHIND if (attributes & BEHIND_BACKGROUND) != 0 # glossary: flag-set
          flipped = (attributes & SIDE_TO_SIDE) != 0 # glossary: flag-set
          lay_pixels(column, colour_numbers, flipped, palette_and_priority)
        end

        private

        def use_blocks(column)
          @used_blocks[column >> BLOCK_SHIFT] = true # glossary: block-number
          @used_blocks[(column + LAST_IN_BLOCK) >> BLOCK_SHIFT] = true # glossary: block-number
          @empty = false
        end

        # The last pixel of the tile is in the lowest bits.
        def lay_pixels(column, colour_numbers, flipped, palette_and_priority)
          pixel = flipped ? column : column + WIDTH - 1
          step = flipped ? 1 : -1

          while colour_numbers != 0
            colour_number = colour_numbers & BackgroundFetcher::PIXEL_MASK # glossary: low-bits
            if colour_number != 0 && @pixels[pixel].zero?
              @pixels[pixel] = palette_and_priority | colour_number # glossary: bits-on
            end
            colour_numbers >>= BackgroundFetcher::BITS_PER_PIXEL # glossary: move-bits
            pixel += step
          end
        end
      end
    end
  end
end

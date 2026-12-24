# frozen_string_literal: true

module Ruby
  module Gbc
    class Ppu
      # The pixels of the objects of one line, laid over each other (https://gbdev.io/pandocs/OAM.html). The renderer
      # mixes them with the background.
      #
      # Who is in front is decided among the objects alone. A pixel that has to stay behind the background still hides
      # those of the other objects (https://gbdev.io/pandocs/OAM.html#interaction-with-bg-over-obj-flag).
      class ObjectLine
        # Where they are in the 4 bytes of an object, after Y and X.
        TILE = 2
        ATTRIBUTES = 3

        # https://gbdev.io/pandocs/OAM.html#byte-3--attributesflags
        BEHIND_BACKGROUND = Bits::BIT_7
        UPSIDE_DOWN = Bits::BIT_6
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

        TILE_SHIFT = 4
        BYTES_PER_ROW = 2
        ROW_MASK = ObjectSearch::HEIGHT - 1
        TALL_ROW_MASK = ObjectSearch::TALL_HEIGHT - 1
        # The number of the first tile of a tall object is even. If its lowest bit is on, the console ignores it
        # (https://gbdev.io/pandocs/OAM.html#byte-2--tile-index).
        EVEN_TILE_MASK = 0xFE

        # One for each X. It is always the same list, so that the renderer can keep it.
        attr_reader :pixels

        # Whether the objects have two tiles, one over the other
        # (https://gbdev.io/pandocs/LCDC.html#lcdc2--obj-size).
        attr_writer :tall

        def initialize(video_bytes:, object_bytes:, tall: false)
          @video_bytes = video_bytes
          @object_bytes = object_bytes
          @tall = tall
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

        # Lays the objects that a search found, from the last to the first, so that the one in front stays on top.
        def lay(search)
          clear unless @empty

          place = search.size
          while place.positive?
            place -= 1
            column = search.columns[place]
            lay_object(column, search.rows[place], search.addresses[place]) if column < PAST_SCREEN
          end
        end

        private

        def clear
          @pixels.fill(0)
          @used_blocks.fill(false)
          @empty = true
        end

        def lay_object(column, row, address)
          attributes = @object_bytes[address + ATTRIBUTES]
          @used_blocks[column >> BLOCK_SHIFT] = true # glossary: block-number
          @used_blocks[(column + LAST_IN_BLOCK) >> BLOCK_SHIFT] = true # glossary: block-number
          @empty = false

          row ^= TALL_ROW_MASK if (attributes & UPSIDE_DOWN) != 0 # glossary: flag-set
          lay_pixels(column, tile_row(@object_bytes[address + TILE], row), attributes)
        end

        # The colour numbers of 8 pixels, as `BackgroundFetcher#row` has them. The tiles are always those of $8000.
        def tile_row(tile, row)
          if @tall
            tile &= EVEN_TILE_MASK # glossary: bits-off
          else
            row &= ROW_MASK # glossary: low-bits
          end
          address = (tile << TILE_SHIFT) + (row * BYTES_PER_ROW) # glossary: move-bits

          BackgroundFetcher::LOW_BITS[@video_bytes[address]] + BackgroundFetcher::HIGH_BITS[@video_bytes[address + 1]]
        end

        def lay_pixels(column, colour_numbers, attributes)
          kind = (attributes >> PALETTE_SHIFT) & PALETTE_MASK # glossary: bit-field
          kind |= BEHIND if (attributes & BEHIND_BACKGROUND) != 0 # glossary: flag-set
          flipped = (attributes & SIDE_TO_SIDE) != 0 # glossary: flag-set
          # The last pixel of the tile is in the lowest bits.
          pixel = flipped ? column : column + WIDTH - 1
          step = flipped ? 1 : -1

          while colour_numbers != 0
            colour_number = colour_numbers & BackgroundFetcher::PIXEL_MASK # glossary: low-bits
            @pixels[pixel] = kind | colour_number if colour_number != 0 # glossary: bits-on
            colour_numbers >>= BackgroundFetcher::BITS_PER_PIXEL # glossary: move-bits
            pixel += step
          end
        end
      end
    end
  end
end

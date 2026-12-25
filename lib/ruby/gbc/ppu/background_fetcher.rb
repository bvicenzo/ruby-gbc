# frozen_string_literal: true

module Ruby
  module Gbc
    class Ppu
      # Reads the background, or the window over it, from video RAM, one row of a tile at a time: the number of the
      # tile, from a map, and then its two bytes (https://gbdev.io/pandocs/pixel_fifo.html#fifo-pixel-fetcher). Each of
      # the three reads uses the registers as they are in its moment.
      class BackgroundFetcher
        # Where things are in the video RAM (https://gbdev.io/pandocs/Tile_Maps.html), from its start.
        FIRST_MAP = 0x9800 - VideoMemory::START
        SECOND_MAP = 0x9C00 - VideoMemory::START
        # Tiles 0 to 127, when LCDC says that they are not the ones at the start
        # (https://gbdev.io/pandocs/Tile_Data.html).
        OTHER_FIRST_TILES = 0x9000 - VideoMemory::START
        # From here on, a number is of the same tile in both ways of counting them.
        FIRST_SHARED_TILE = 128

        # A tile has 8 rows of 8 pixels, with 2 bytes for each row.
        BYTES_PER_TILE = 16
        ROW_IN_TILE_MASK = 0b111
        # A map has 32 rows of 32 tiles, and goes round: after the last comes the first.
        TILES_PER_MAP_ROW = 32
        MAP_COLUMN_MASK = TILES_PER_MAP_ROW - 1
        MAP_PIXEL_MASK = 0xFF
        # A number of pixels, shifted right by this, is one of tiles.
        TILE_SHIFT = 3
        TILE_WIDTH = 8

        # In a row, each pixel has 2 bits for its colour number.
        BITS_PER_PIXEL = 2
        PIXEL_MASK = (1 << BITS_PER_PIXEL) - 1
        # The first pixel of the row, the leftmost, is at the top.
        FIRST_PIXEL_SHIFT = (TILE_WIDTH - 1) * BITS_PER_PIXEL
        ROW_MASK = (1 << (TILE_WIDTH * BITS_PER_PIXEL)) - 1

        # https://gbdev.io/pandocs/LCDC.html
        MAP_SELECT = Bits::BIT_3
        TILES_SELECT = Bits::BIT_4
        WINDOW_MAP_SELECT = Bits::BIT_6

        # The 8 bits of a byte spread over a row, which has 2 bits for each pixel. The first byte of a tile's row has
        # the low bit of each colour number, and the second the high bit.
        LOW_BITS = Array.new(256) { |byte| (0..7).sum { |bit| byte[bit] * (4**bit) } }.freeze
        HIGH_BITS = LOW_BITS.map { |spread| spread * 2 }.freeze

        attr_writer :scroll_x, :scroll_y

        # The last row that was read: the colour numbers of 8 pixels, with 2 bits for each, the leftmost at the top.
        attr_reader :row

        # `video_bytes` is what the video RAM has. The PPU reads it directly, because the locks are for the CPU.
        def initialize(video_bytes, scroll_x: 0, scroll_y: 0, control: TILES_SELECT)
          @video_bytes = video_bytes
          @scroll_x = scroll_x
          @scroll_y = scroll_y
          @tile = 0
          @low_bits = 0
          @row = 0
          @window = false
          @window_row = 0
          @window_column = 0
          self.control = control
        end

        # LCDC says which maps and which tiles.
        def control=(value)
          @window_enabled = (value & WindowPosition::ENABLE) != 0 # glossary: flag-set
          @window_map = (value & WINDOW_MAP_SELECT) == 0 ? FIRST_MAP : SECOND_MAP # glossary: flag-clear
          @map = (value & MAP_SELECT) == 0 ? FIRST_MAP : SECOND_MAP # glossary: flag-clear
          @first_tiles = (value & TILES_SELECT) == 0 ? OTHER_FIRST_TILES : 0 # glossary: flag-clear
        end

        # From the next tile on, reads one row of the window, which does not scroll. `tile` is the first of its tiles.
        def show_window(row, tile: 0)
          @window = true
          @window_row = row
          @window_column = tile
        end

        def show_background
          @window = false
        end

        def window? = @window

        # The three reads at once. Gives the row.
        def fetch_row(line, position)
          fetch_tile(line, position)
          address = row_address(line)

          @row = HIGH_BITS[@video_bytes[address + 1]] + LOW_BITS[@video_bytes[address]]
        end

        # `position` is the column of the screen whose pixel comes out next, and it is negative while the first ones are
        # dropped. The tile to read is the one after that pixel's. If the window went off in the middle of the line, the
        # background is back.
        def fetch_tile(line, position)
          @window = false unless @window_enabled
          return fetch_window_tile if @window

          column = position < -TILE_WIDTH ? @scroll_x : @scroll_x + position + TILE_WIDTH
          map_column = (column >> TILE_SHIFT) & MAP_COLUMN_MASK # glossary: bit-field
          map_row = ((line + @scroll_y) & MAP_PIXEL_MASK) >> TILE_SHIFT # glossary: bit-field

          read_entry(@map + (map_row * TILES_PER_MAP_ROW) + map_column)
        end

        def fetch_low(line)
          @low_bits = LOW_BITS[@video_bytes[row_address(line)]]
        end

        def fetch_high(line)
          @row = HIGH_BITS[@video_bytes[row_address(line) + 1]] + @low_bits
        end

        private

        def fetch_window_tile
          map_row = @window_row >> TILE_SHIFT # glossary: bit-field

          read_entry(@window_map + (map_row * TILES_PER_MAP_ROW) + @window_column)
          @window_column = (@window_column + 1) & MAP_COLUMN_MASK # glossary: low-bits
        end

        # What a map has for one tile: here only its number.
        def read_entry(address)
          @tile = @video_bytes[address]
        end

        def row_address(line)
          row = (@window ? @window_row : line + @scroll_y) & ROW_IN_TILE_MASK # glossary: low-bits
          tiles = @tile < FIRST_SHARED_TILE ? @first_tiles : 0

          tiles + (@tile * BYTES_PER_TILE) + (row * 2)
        end
      end
    end
  end
end

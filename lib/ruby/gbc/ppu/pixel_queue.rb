# frozen_string_literal: true

module Ruby
  module Gbc
    class Ppu
      # The pixels of the background, or of the window, that wait to come out, and the reading of the tile that will
      # follow them (https://gbdev.io/pandocs/pixel_fifo.html). The fetcher reads a tile in 6 dots, and waits for the
      # queue to be empty to put its 8 pixels there.
      #
      # Each of the three reads takes two dots, and uses the registers as they are in the second. Plan 14 has the table.
      class PixelQueue
        # The dots of a tile, from when the fetcher starts with it.
        TILE_CHOSEN = 0
        TILE_READ = 1
        LOW_READ = 3
        HIGH_READ = 5
        ROW_READY = 6

        # The queue is one Integer with 2 bits for each pixel, the first to come out at the top. A row that the fetcher
        # read goes into it as it is.
        TILE_WIDTH = BackgroundFetcher::TILE_WIDTH
        BITS_PER_PIXEL = BackgroundFetcher::BITS_PER_PIXEL
        FIRST_PIXEL_SHIFT = BackgroundFetcher::FIRST_PIXEL_SHIFT
        QUEUE_MASK = BackgroundFetcher::ROW_MASK
        # Times one of these, the queue is shifted to the left by so many pixels. The JITs compile a multiplication
        # inline, and not a shift by an amount that varies.
        SHIFTS_BY_PIXELS = Array.new(TILE_WIDTH + 1) { |count| 1 << (count * BITS_PER_PIXEL) }.freeze

        attr_reader :fetcher

        # What is in the queue. When a tile starts to be read, it is all of its 8 pixels.
        attr_reader :pixels

        # How many pixels are in it.
        attr_reader :size

        def initialize(fetcher)
          @fetcher = fetcher
          @position = 0
          start_line
        end

        # A line starts with 8 pixels that come from no tile, and that nobody will see.
        def start_line
          restart
          @size = TILE_WIDTH
        end

        # Forgets what it has, and starts to read another tile.
        def restart
          @pixels = 0
          @size = 0
          @fetch_dot = TILE_CHOSEN
        end

        def empty? = @size.zero?

        # The fetcher starts with a tile in this dot, right after the queue was filled.
        def tile_starting? = @fetch_dot == TILE_CHOSEN

        # Whether the row of the tile can go into the queue.
        def fill_due? = @size.zero? && @fetch_dot >= ROW_READY

        # An object is read when the tile is, and never with the queue empty.
        def object_allowed? = @fetch_dot >= HIGH_READ && @size > 0

        # With the queue empty, the row goes there after these dots.
        def dots_until_row = ROW_READY - @fetch_dot

        # With pixels in the queue, an object that starts here can be read after these dots.
        def dots_until_object_allowed = @fetch_dot < HIGH_READ ? HIGH_READ - @fetch_dot : 0

        # One dot of the fetcher. `position` is that of the next pixel to come out.
        def advance(line, position)
          case @fetch_dot
          when TILE_CHOSEN then @position = position
          when TILE_READ then @fetcher.fetch_tile(line, @position)
          when LOW_READ then @fetcher.fetch_low(line)
          when HIGH_READ then @fetcher.fetch_high(line)
          end
          @fetch_dot += 1
        end

        # As many dots at once. `position` is that of the first of them.
        def advance_by(dots, line, position)
          last_dot = @fetch_dot + dots
          if last_dot >= ROW_READY
            read_what_is_left(line, position)
          else
            advance(line, position) while @fetch_dot < last_dot
          end
          @fetch_dot = last_dot
        end

        def fill
          @pixels = @fetcher.row
          @size = TILE_WIDTH
          @fetch_dot = TILE_CHOSEN
        end

        # A pixel of the colour number 0 goes before the row, which still waits.
        def fill_with_gap
          @pixels = 0
          @size = 1
        end

        # The colour number of the first pixel, which leaves the queue.
        def take
          pixel = @pixels >> FIRST_PIXEL_SHIFT # glossary: bit-field
          @pixels = (@pixels << BITS_PER_PIXEL) & QUEUE_MASK # glossary: move-bits
          @size -= 1

          pixel
        end

        # Takes the first pixels out.
        def drop(count)
          @pixels = (@pixels * SHIFTS_BY_PIXELS[count]) & QUEUE_MASK # glossary: move-bits
          @size -= count
        end

        # When all the 8 pixels came out at once, the three reads of the next tile are done at once too.
        def next_tile(line, position)
          @pixels = @fetcher.fetch_row(line, position)
        end

        private

        def read_what_is_left(line, position)
          if @fetch_dot <= TILE_READ
            @fetcher.fetch_row(line, @fetch_dot == TILE_CHOSEN ? position : @position)
          elsif @fetch_dot <= HIGH_READ
            @fetcher.fetch_low(line) if @fetch_dot <= LOW_READ
            @fetcher.fetch_high(line)
          end
        end
      end
    end
  end
end

# frozen_string_literal: true

module Ruby
  module Gbc
    class Ppu
      # Draws the lines of the picture. It works late: nobody sees a pixel before the frame ends, so it stays behind the
      # clock until something that changes the picture is about to be written, or until the frame ends, and then catches
      # up (docs/architecture.md, Rendering).
      #
      # In each dot of mode 3 the PPU takes a pixel from the front of a queue and puts it on the screen, while a fetcher
      # reads the next tile. When the queue is empty, the 8 pixels of that tile go into it
      # (https://gbdev.io/pandocs/pixel_fifo.html). Plan 11 has the table of dots. Where the window starts, the queue is
      # emptied, and the fetcher goes on with the tiles of the window (plan 12).
      #
      # When 8 dots in a row have to be drawn, the tile goes to the screen at once; `draw_dot` does the rest, and is
      # what defines the right answer.
      class Renderer
        DOTS_PER_LINE = FrameTiming::DOTS_PER_LINE
        VBLANK_LENGTH = (FrameTiming::LINES_PER_FRAME - Picture::HEIGHT) * DOTS_PER_LINE

        # From the start of a line, the dot in which the first pixel leaves the queue. STAT says mode 3 since 2 dots
        # before. It is the dot of SameBoy, and suits the pictures of Gambatte and Mealybug (plan 11).
        START = FrameTiming::DRAWING_START + 2

        # The position is the column of the screen whose pixel comes out next. A line starts with 16 pixels to drop: the
        # queue has 8 that come from no tile. While the position is one of the first 8, the PPU compares it with the
        # fine scroll, and when they agree it jumps over the others. So a scroll of 3 takes 3 dots more. SameBoy counts
        # like this (https://github.com/LIJI32/SameBoy/blob/master/Core/display.c, render_pixel_if_possible).
        LINE_START = -16
        FINE_SCROLL_FOUND = -8
        LAST_WITH_NO_FINE_SCROLL = -9
        FIRST_COLUMN = 0
        LAST_TILE_COLUMN = Picture::WIDTH - BackgroundFetcher::TILE_WIDTH
        FINE_SCROLL_MASK = 0b111

        # The queue is one Integer with 2 bits for each pixel, the first to come out at the top. A row that the fetcher
        # read goes into it as it is.
        TILE_WIDTH = BackgroundFetcher::TILE_WIDTH
        BITS_PER_PIXEL = BackgroundFetcher::BITS_PER_PIXEL
        PIXEL_MASK = BackgroundFetcher::PIXEL_MASK
        FIRST_PIXEL_SHIFT = (TILE_WIDTH - 1) * BITS_PER_PIXEL
        QUEUE_MASK = (1 << (TILE_WIDTH * BITS_PER_PIXEL)) - 1

        # The dots of the three reads of a tile, from when the fetcher starts with it, and the first in which the row
        # may go into the queue, if it is empty. That is why the window takes 6 dots to start
        # (https://gbdev.io/pandocs/Rendering.html#mode-3-length).
        TILE_READ = 0
        LOW_READ = 2
        HIGH_READ = 4
        ROW_READY = 6

        # From the start of a line, the dot in which it is compared with WY. SameBoy does it then
        # (GB_display_run, https://github.com/LIJI32/SameBoy/blob/master/Core/display.c). No picture judges it.
        LINE_COMPARED = 1
        # A window that waited since the line before starts with its second tile. The first would have been behind the
        # pixels that nobody sees.
        FIRST_TILE_AFTER_WAIT = 1
        # Where the window starts with WX = 0, and the dot more that it takes when the fine scroll cuts it.
        BEFORE_SCREEN = -WindowPosition::COLUMNS_BEFORE_SCREEN
        CUT_WINDOW_DOTS = 1

        # https://gbdev.io/pandocs/LCDC.html#lcdc0--bg-and-window-enablepriority
        BACKGROUND_ENABLE = Bits::BIT_0

        # `fetcher` reads the tiles, and `picture` has the pixels. It draws nothing until `start`.
        def initialize(fetcher:, picture:)
          @fetcher = fetcher
          @picture = picture
          @colours = picture.background_colours
          @background_palette = 0
          @control = BACKGROUND_ENABLE
          @scroll_x = 0
          @window = WindowPosition.new
          @line = 0
          @line_start = NEVER
          start_line
        end

        # A frame starts at some dot of the clock, and the others come after it.
        def start(dot)
          @window.restart
          @line = 0
          @line_start = dot
          start_line
        end

        def stop
          @next_dot = NEVER
        end

        # Draws what comes before some dot.
        def catch_up(dot)
          advance(dot) while @next_dot < dot
        end

        # Each of these takes the dot in which the CPU ended a write, draws what comes before it, and changes what the
        # register does: the new value counts from that dot on. Plan 11 says what judges each register, and how closely.
        def change_scroll_x(dot, value)
          catch_up(dot)
          @scroll_x = value
          @fetcher.scroll_x = value
        end

        def change_scroll_y(dot, value)
          catch_up(dot)
          @fetcher.scroll_y = value
        end

        # This one counts a dot later (plan 12, decision 5).
        def change_window_x(dot, value)
          catch_up(dot + 1)
          @window.window_x = value
        end

        def change_window_y(dot, value)
          catch_up(dot)
          compare_line(dot)
          @window.window_y = value
        end

        # In the dot before, the screen has the old value and the new one together.
        def change_background_palette(dot, value)
          catch_up(dot - 1)
          @picture.background_palette = @background_palette | value # glossary: bits-on
          catch_up(dot)
          @picture.background_palette = value
          @background_palette = value
        end

        # The bit of the background is like the palette, and the others are not.
        def change_control(dot, value)
          catch_up(dot - 1)
          @control |= value & BACKGROUND_ENABLE # glossary: bits-on
          catch_up(dot)
          compare_line(dot)
          @control = value
          @fetcher.control = value
          @window.control = value
        end

        private

        def start_line
          @next_dot = @line_start + START
          @position = LINE_START
          @queue = 0
          @queued = TILE_WIDTH
          @fetch_dot = 0
        end

        # The line reaches the window with the registers of that moment, so this comes before a write to one of them,
        # and before the first pixel.
        def compare_line(dot)
          @window.reach_line(@line) if dot > @line_start + LINE_COMPARED
        end

        def finish_line
          @window.finish_line(@fetcher.window?)
          @line += 1
          @line_start += DOTS_PER_LINE
          if @line == Picture::HEIGHT
            @line = 0
            @line_start += VBLANK_LENGTH
          end
          start_line
        end

        # When the fetcher starts with a tile the queue has just been filled, so that is when a whole tile can go, if
        # the window does not start in the middle of it.
        def advance(dot)
          if @fetch_dot == TILE_READ && @next_dot + TILE_WIDTH <= dot && whole_tile?
            draw_tile
          else
            draw_dot
          end
        end

        def whole_tile?
          return false unless @position.between?(FIRST_COLUMN, LAST_TILE_COLUMN)

          # A `between?` here takes 15% more time to draw a frame (docs/benchmarks.md, The window).
          window_start = @window.start_column
          window_start < @position || window_start >= @position + TILE_WIDTH
        end

        # rubocop:disable-next Metrics/AbcSize
        def draw_tile
          frame = @picture.drawn_frame
          colours = @colours
          pixels = background? ? @queue : 0
          column = (@line * Picture::WIDTH) + @position
          frame[column] = colours[pixels >> FIRST_PIXEL_SHIFT] # glossary: bit-field
          frame[column + 1] = colours[(pixels >> 12) & PIXEL_MASK] # glossary: bit-field
          frame[column + 2] = colours[(pixels >> 10) & PIXEL_MASK] # glossary: bit-field
          frame[column + 3] = colours[(pixels >> 8) & PIXEL_MASK] # glossary: bit-field
          frame[column + 4] = colours[(pixels >> 6) & PIXEL_MASK] # glossary: bit-field
          frame[column + 5] = colours[(pixels >> 4) & PIXEL_MASK] # glossary: bit-field
          frame[column + 6] = colours[(pixels >> 2) & PIXEL_MASK] # glossary: bit-field
          frame[column + 7] = colours[pixels & PIXEL_MASK] # glossary: low-bits
          @position += TILE_WIDTH
          return finish_line if @position == Picture::WIDTH

          # In the dot of the first read, 7 of the 8 pixels had not come out yet.
          @fetcher.fetch_row(@line, @position - (TILE_WIDTH - 1))
          @queue = @fetcher.row
          @next_dot += TILE_WIDTH
        end

        def draw_dot
          start_drawing if @next_dot == @line_start + START
          @next_dot += 1
          start_window if window_starts?
          take_pixel unless @queued.zero?
          return finish_line if @position == Picture::WIDTH

          run_fetcher
        end

        # The first dot of a line. It has the window from there on only if it waited since the line before.
        def start_drawing
          compare_line(@next_dot)
          return @fetcher.show_background unless @window.start_drawing

          @fetcher.show_window(@window.next_row, tile: FIRST_TILE_AFTER_WAIT)
        end

        def window_starts?
          return false if @fetcher.window?
          return true if @position == @window.start_column

          # With WX = 0, it starts before the fine scroll drops its pixels, so it is cut too.
          @window.start_column == BEFORE_SCREEN && @position < BEFORE_SCREEN && !fine_scroll_here?
        end

        def start_window
          @fetcher.show_window(@window.next_row)
          @next_dot += CUT_WINDOW_DOTS if @position < BEFORE_SCREEN
          @queue = 0
          @queued = 0
          @fetch_dot = TILE_READ
        end

        def take_pixel
          pixel = @queue >> FIRST_PIXEL_SHIFT # glossary: bit-field
          @queue = (@queue << BITS_PER_PIXEL) & QUEUE_MASK # glossary: move-bits
          @queued -= 1
          return drop_pixel if @position < FIRST_COLUMN

          @picture.drawn_frame[(@line * Picture::WIDTH) + @position] = @colours[background? ? pixel : 0]
          @position += 1
        end

        # When none of the first 8 positions agreed, because SCX changed in the middle, the count starts again.
        def drop_pixel
          if @position < FINE_SCROLL_FOUND && fine_scroll_here?
            @position = FINE_SCROLL_FOUND + 1
          elsif @position == LAST_WITH_NO_FINE_SCROLL
            @position = LINE_START
          else
            @position += 1
          end
        end

        def fine_scroll_here?
          (@position & FINE_SCROLL_MASK) == (@scroll_x & FINE_SCROLL_MASK) # glossary: low-bits
        end

        def run_fetcher
          case @fetch_dot
          when TILE_READ then @fetcher.fetch_tile(@line, @position)
          when LOW_READ then @fetcher.fetch_low(@line)
          when HIGH_READ then @fetcher.fetch_high(@line)
          end
          @fetch_dot += 1
          fill_queue if @queued.zero? && @fetch_dot >= ROW_READY
        end

        def fill_queue
          @queue = @fetcher.row
          @queued = TILE_WIDTH
          @fetch_dot = TILE_READ
        end

        def background?
          (@control & BACKGROUND_ENABLE) != 0 # glossary: flag-set
        end
      end
    end
  end
end

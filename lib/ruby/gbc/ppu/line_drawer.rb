# frozen_string_literal: true

module Ruby
  module Gbc
    class Ppu
      # Draws one line at a time. In each dot of mode 3 a pixel leaves the `PixelQueue` and goes to the screen, through
      # the `PixelMixer`. Three things delay it: the pixels that the fine scroll drops, the start of the window, and the
      # objects, which are read by the `ObjectReader`. So this is also what knows when a line ends. Plan 14 has the
      # dots.
      #
      # When 8 dots in a row have to be drawn, the tile goes to the screen at once; `draw_dot` does the rest, and is
      # what defines the right answer.
      class LineDrawer
        TILE_WIDTH = BackgroundFetcher::TILE_WIDTH

        # The position is the column of the screen whose pixel comes out next. A line starts with 16 pixels to drop: the
        # queue has 8 that come from no tile. While the position is one of the first 8, the PPU compares it with the
        # fine scroll, and when they agree it jumps over the others. So a scroll of 3 takes 3 dots more. SameBoy counts
        # like this (https://github.com/LIJI32/SameBoy/blob/master/Core/display.c, render_pixel_if_possible).
        LINE_START = -16
        FINE_SCROLL_FOUND = -8
        LAST_WITH_NO_FINE_SCROLL = -9
        FIRST_COLUMN = 0
        LAST_TILE_COLUMN = Picture::WIDTH - TILE_WIDTH
        FINE_SCROLL_MASK = 0b111
        # Before all those that exist.
        NO_POSITION = LINE_START - 1

        # A window that waited since the line before starts with its second tile. The first would have been behind the
        # pixels that nobody sees.
        FIRST_TILE_AFTER_WAIT = 1
        # Where the window starts with WX = 0, and the dot more that it takes when the fine scroll cuts it.
        BEFORE_SCREEN = -WindowPosition::COLUMNS_BEFORE_SCREEN
        CUT_WINDOW_DOTS = 1

        # An X, that of an object, has the column plus 8. It cannot be negative.
        COLUMNS_BEFORE_SCREEN = ObjectLine::COLUMNS_BEFORE_SCREEN

        # The next dot to draw, and the column of the screen whose pixel comes out then.
        attr_reader :next_dot, :position

        # `fetcher` reads the tiles, `object_search` finds the objects and `object_reader` reads them, `window` says
        # where the window starts, and `mixer` gets the pixels.
        def initialize(fetcher:, object_search:, object_reader:, window:, mixer:)
          @fetcher = fetcher
          @queue = PixelQueue.new(fetcher)
          @object_search = object_search
          @object_reader = object_reader
          @window = window
          @mixer = mixer
          @scroll_x = 0
          @window_x_changed_at = NEVER
          start(0, NEVER)
        end

        # The line will start to be drawn in some dot.
        def start(line, first_dot)
          @line = line
          @first_dot = first_dot
          @next_dot = first_dot
          @position = LINE_START
          @finished = false
          @window_starting = false
          @gap_allowed = true
          @gap_due = false
          @queue.start_line
        end

        # Draws what comes before some dot. Says whether the line is over.
        def draw_until(dot)
          draw(dot) while @next_dot < dot && !@finished

          @finished
        end

        # The first dot in which the line can end, if nothing else delays it.
        def earliest_end = @next_dot + Picture::WIDTH - [@position, FINE_SCROLL_FOUND].max

        attr_writer :scroll_x

        # WX was written in some dot, and the next one does not notice a window that is late.
        attr_writer :window_x_changed_at

        # The window goes off in LCDC. If its first tile is still being read, it leaves no gap in this line.
        def window_goes_off
          @gap_allowed = false if @window_starting
        end

        private

        # When the fetcher starts with a tile the queue has just been filled, so that is when a whole tile can go.
        def draw(dot)
          if @queue.tile_starting? && @next_dot + TILE_WIDTH <= dot && @position >= FIRST_COLUMN
            last_position = last_whole_tile
            return draw_tiles(dot, last_position) if @position <= last_position
          end

          draw_dot
        end

        # The last position, from this one on, in which a whole tile can go with nothing in its way: the end of the line,
        # an object or the window. It is before this one if none can. Asking it once for many tiles takes a tenth of the
        # time off a frame (docs/benchmarks.md, The length of a line).
        def last_whole_tile
          return NO_POSITION unless @mixer.free_tile?(@position)

          last = [@object_reader.next_column - COLUMNS_BEFORE_SCREEN - TILE_WIDTH, LAST_TILE_COLUMN].min
          last = [last, @window.last_position_before(@position)].min

          @mixer.free_line? || last < @position ? last : @position
        end

        def draw_tiles(dot, last_position)
          draw_tile while @position <= last_position && @next_dot + TILE_WIDTH <= dot && !@finished
        end

        def draw_tile
          @mixer.put_tile(@line, @position, @queue.pixels)
          @position += TILE_WIDTH
          @next_dot += TILE_WIDTH
          return @finished = true if @position == Picture::WIDTH

          # When the next tile started to be read, 7 of the 8 pixels had not come out yet.
          @queue.next_tile(@line, @position - (TILE_WIDTH - 1))
        end

        def draw_dot
          start_drawing if @next_dot == @first_dot
          @next_dot += 1
          @object_reader.finish
          look_for_window_and_objects unless @object_reader.reading?
          return read_object if @object_reader.reading?

          take_pixel unless @queue.empty?
          return @finished = true if @position == Picture::WIDTH

          run_fetcher
        end

        # The first dot of a line. It has the window from there on only if it waited since the line before.
        def start_drawing
          @object_search.catch_up(@next_dot)
          @object_reader.start_line(@object_search)
          @window.reach_line(@line)
          return @fetcher.show_background unless @window.start_drawing

          @fetcher.show_window(@window.next_row, tile: FIRST_TILE_AFTER_WAIT)
        end

        def look_for_window_and_objects
          if @fetcher.window?
            @gap_due = true if @window.first_column_at?(@position) && !@window_starting && @queue.tile_starting?
          elsif window_starts?
            start_window
          end

          # The pixels before the column 0 of the background count as that of X = 0.
          @object_reader.look_at(@position < FINE_SCROLL_FOUND ? 0 : @position + COLUMNS_BEFORE_SCREEN)
        end

        def window_starts?
          return true if @position == @window.start_column
          return late_window? if @window.late_at?(@position)

          # With WX = 0, it starts before the fine scroll drops its pixels, so it is cut too.
          @window.start_column == BEFORE_SCREEN && @position < BEFORE_SCREEN && !fine_scroll_here?
        end

        # The window should have started one column before. It starts now, unless WX has just changed.
        def late_window?
          return false if @next_dot - 1 == @window_x_changed_at

          @mixer.fall_behind if @position.positive?
          true
        end

        def start_window
          @fetcher.show_window(@window.next_row)
          @next_dot += CUT_WINDOW_DOTS if @position < BEFORE_SCREEN
          @window_starting = true
          @queue.restart
        end

        # First the tile has to be ready, and then the object is read. No pixel comes out.
        def read_object
          return run_fetcher unless @object_reader.started? || @queue.object_allowed?

          run_fetcher if @object_reader.shares_dot_with_fetcher?
          @object_reader.advance
        end

        def take_pixel
          pixel = @gap_due ? 0 : @queue.take
          @gap_due = false
          @window_starting = false
          return drop_pixel if @position < FIRST_COLUMN

          @mixer.put_pixel(@line, @position, pixel)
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
          @queue.advance(@line, @position)
          return unless @queue.fill_due?

          @gap_allowed && @window.gap_at?(@position) ? @queue.fill_with_gap : @queue.fill
        end
      end
    end
  end
end

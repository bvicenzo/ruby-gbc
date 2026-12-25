# frozen_string_literal: true

module Ruby
  module Gbc
    class Ppu
      class LineDrawer
        # Draws many dots at once, where nothing gets in their way. Nothing here says how the console works: that is in
        # `LineDrawer#draw_dot`. Each leap gives the same as so many of those dots, and only takes less time
        # (docs/benchmarks.md, The drawing of whole games). `RandomPictures`, in the specs, compares the two ways.
        #
        # What stops a leap is the dot up to which the line has to be drawn, because a register may change there; the
        # next object; the window; and the end of the line.
        module Leaps
          LAST_TILE_COLUMN = Picture::WIDTH - BackgroundFetcher::TILE_WIDTH
          # Before all those that exist.
          NO_POSITION = -Picture::WIDTH
          # The fewest pixels for which a leap is worth it.
          FEWEST_PIXELS = 2

          private

          # Draws at least one dot, and none from this one on.
          def draw(dot)
            last_position = last_tile_position(dot)
            return draw_tiles(dot, last_position) if @position <= last_position
            return finish_object(dot) if @object_reader.reading?

            @object_reader.finish
            count = free_pixels(dot)
            count < FEWEST_PIXELS ? draw_delay(dot) : draw_pixels(count)
          end

          # The last position, from this one on, in which a whole tile can go with nothing in its way: the end of the
          # line, an object or the window. It is before this one if none can. Asking it once for many tiles takes a
          # tenth of the time off a frame (docs/benchmarks.md, The length of a line).
          def last_tile_position(dot)
            return NO_POSITION unless tile_ready?(dot) && @mixer.free_tile?(@position)

            before_object = @object_reader.next_column - COLUMNS_BEFORE_SCREEN - TILE_WIDTH

            [before_object, @window.last_position_before(@position), LAST_TILE_COLUMN].min
          end

          # When the fetcher starts with a tile the queue has just been filled, so it has 8 pixels.
          def tile_ready?(dot)
            @queue.tile_starting? && @next_dot + TILE_WIDTH <= dot && @position >= FIRST_COLUMN
          end

          def draw_tiles(dot, last_position)
            draw_tile while @position <= last_position && @next_dot + TILE_WIDTH <= dot && !@finished
          end

          def draw_tile
            @mixer.put_tile(@line, @position, @queue.pixels)
            @window_starting = false
            @position += TILE_WIDTH
            @next_dot += TILE_WIDTH
            return @finished = true if @position == Picture::WIDTH

            # When the next tile started to be read, 7 of the 8 pixels had not come out yet.
            @queue.next_tile(@line, @position - (TILE_WIDTH - 1))
          end

          # How many pixels of the queue can come out one after the other. There may be none, or less than none. The
          # first ones of a line are left out, because the fine scroll chooses among them, and so is the pixel of a gap,
          # which is not in the queue.
          def free_pixels(dot)
            return 0 if @gap_due || @position < FINE_SCROLL_FOUND

            before_dot = dot - @next_dot
            before_object = @object_reader.next_column - COLUMNS_BEFORE_SCREEN - @position
            before_window = @window.last_position_before(@position) + TILE_WIDTH - @position
            before_end = Picture::WIDTH - @position

            [@queue.size, before_dot, before_object, before_window, before_end].min
          end

          def draw_pixels(count)
            @mixer.put_pixels(@line, @position, @queue.pixels, count)
            @queue.drop(count)
            @window_starting = false
            second_position = @position + 1
            @position += count
            @next_dot += count
            @finished = @position == Picture::WIDTH

            # In the dot of the last pixel of a line, the fetcher does nothing.
            @queue.advance_by(@finished ? count - 1 : count, @line, second_position)
            fill_queue if @queue.fill_due? && !@finished
          end

          # No pixel can come out, or only one. While an object is read, or the first tile of the window, none does.
          def draw_delay(dot)
            object_position = @object_reader.next_column - COLUMNS_BEFORE_SCREEN
            return read_object_at_once(dot) if object_position == @position
            return read_window_tile(dot) if @window_starting && @queue.empty?

            draw_dot
          end

          # An object that starts here waits for the tile, and then takes its dots.
          def read_object_at_once(dot)
            dots = @queue.dots_until_object_allowed + ObjectReader::DOTS
            window_far = @window.last_position_before(@position) + TILE_WIDTH > @position
            return draw_dot if @queue.empty? || @next_dot + dots > dot || !window_far

            @object_reader.look_at(@position + COLUMNS_BEFORE_SCREEN)
            return draw_dot unless @object_reader.reading?

            @object_reader.read_rest
            advance_fetcher(dots)
          end

          # An object whose reading a dot has already started.
          def finish_object(dot)
            dots = @object_reader.dots_left
            return draw_dot if !@object_reader.started? || @next_dot + dots > dot

            @object_reader.read_rest
            advance_fetcher(dots)
          end

          # If the window goes off now, the fetcher may leave it, and then the window can start again.
          def read_window_tile(dot)
            dots = @queue.dots_until_row
            return draw_dot if !@fetcher.window? || @next_dot + dots > dot

            advance_fetcher(dots)
            fill_queue
          end

          # Dots in which no pixel comes out.
          def advance_fetcher(dots)
            @queue.advance_by(dots, @line, @position)
            @next_dot += dots
          end

          # The 8 pixels that come from no tile, at the start of a line. Those of the fine scroll go with them.
          def leap_to_first_tile(dot)
            return if @fetcher.window? || @next_dot + TILE_WIDTH > dot
            return if @object_reader.next_column < COLUMNS_BEFORE_SCREEN || !@window.nothing_before_screen?

            @queue.next_tile(@line, @position)
            @position = -(@scroll_x & FINE_SCROLL_MASK) # glossary: low-bits
            @next_dot += TILE_WIDTH
          end
        end
      end
    end
  end
end

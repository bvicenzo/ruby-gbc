# frozen_string_literal: true

module Ruby
  module Gbc
    class Ppu
      # Says where the window starts in a line, and which of its rows comes next
      # (https://gbdev.io/pandocs/Window.html). It knows no dots: the renderer tells it when each thing happens.
      #
      # The window is in a line if the frame reached it, which is when the line was the one of WY at some moment, and if
      # it is on in LCDC. It has rows of its own: they go on from the last line where it was, and not from the top of
      # the screen.
      class WindowPosition
        # https://gbdev.io/pandocs/LCDC.html#lcdc5--window-enable
        ENABLE = Bits::BIT_5

        # WX has the column plus 7.
        COLUMNS_BEFORE_SCREEN = 7
        # With this WX the window should start in the last column, but the line is over before it does. It waits, and
        # covers the next line from the start (plan 12, "When the window starts").
        WAITS_FOR_NEXT_LINE = 166
        # A column that no line reaches.
        NOWHERE = 256

        # The row is a byte, and the first of a frame is 0.
        BEFORE_FIRST_ROW = Bits::BYTE_MASK
        NO_LINE = -1

        # The column of the screen where the window starts, or `NOWHERE`. The first ones are negative, because a line
        # drops some pixels before its column 0.
        attr_reader :start_column

        # The three are the values of WX, WY and LCDC.
        def initialize(window_x: 0, window_y: 0, control: 0)
          @window_x = window_x
          @window_y = window_y
          @enabled = control.anybits?(ENABLE)
          restart
        end

        # The LCD goes on, or a frame starts.
        def restart
          @line = NO_LINE
          @row = BEFORE_FIRST_ROW
          @frame_reached = false
          @waiting = false
          @covers_line = false
          find_start_column
        end

        # A line of the screen starts. Hearing of the same one twice changes nothing.
        def reach_line(line)
          return if line == @line

          start_frame if line.zero?
          @line = line
          compare_line
        end

        # The new value is compared with the line a dot later, and the renderer says when, by `compare_line`.
        attr_writer :window_y

        # Whether the line is that of WY. The answer is kept until the frame ends. SameBoy and Gambatte ask for the
        # window to be on here, and Pan Docs does not (plan 12, decision 3).
        def compare_line
          @frame_reached ||= @enabled && @window_y == @line
          find_start_column
        end

        def window_x=(value)
          @window_x = value
          find_start_column
        end

        # LCDC says whether the window is on. If it goes on, the line is compared with WY a dot later, as above.
        def control=(value)
          was_enabled = @enabled
          @enabled = value.anybits?(ENABLE)
          next_row if @waiting && @enabled && !was_enabled
          find_start_column
        end

        # The next three are the rules of plan 14, "Three more rules of the window". `position` is the column of the
        # screen whose pixel is about to come out.

        # Whether the window should have started one column before.
        def late_at?(position) = position == @start_column + 1 && @window_x.positive?

        # Whether the pixel would be the first of the window, whatever the window is doing.
        def first_column_at?(position) = @window_x == position + COLUMNS_BEFORE_SCREEN

        # Whether the window is off, and would have started here. The positions that no WX has count as that of WX = 0.
        def gap_at?(position)
          return false if @enabled || !@frame_reached

          position < -COLUMNS_BEFORE_SCREEN ? @window_x.zero? : first_column_at?(position)
        end

        # The last position in which 8 pixels can come out before the window, or any of its rules, has something to do. If
        # that is all behind `position`, or if the window is not in this line and cannot come, it is `NOWHERE`: there is
        # no limit.
        def last_position_before(position)
          return NOWHERE unless @frame_reached || @covers_line

          start = @window_x - COLUMNS_BEFORE_SCREEN

          position > start + 1 ? NOWHERE : start - BackgroundFetcher::TILE_WIDTH - 1
        end

        # Whether the window, and its rules, have nothing to do until the pixel of the column 0 is about to come out.
        def nothing_before_screen?
          return true unless @frame_reached || @covers_line

          @window_x > COLUMNS_BEFORE_SCREEN || (@enabled && @window_x == COLUMNS_BEFORE_SCREEN)
        end

        # The window starts in a line, so one more of its rows is used.
        def next_row
          @row = Bits.wrap_to_byte(@row + 1)
        end

        # The pixels of a line are about to come out. Says whether the window that waited covers it.
        def start_drawing
          @covers_line = @waiting && @enabled
          @waiting = false

          @covers_line
        end

        # The last pixel of a line came out. `shown` says whether the window was in it. If it was not, starting to wait
        # uses a row, as starting in the line does.
        def finish_line(shown)
          @waiting = @frame_reached && @window_x == WAITS_FOR_NEXT_LINE
          next_row if @waiting && @enabled && !shown
        end

        private

        # The window may still wait since the last line of the frame before.
        def start_frame
          @row = BEFORE_FIRST_ROW
          @frame_reached = false
        end

        def find_start_column
          starts = @enabled && @frame_reached && @window_x < WAITS_FOR_NEXT_LINE

          @start_column = starts ? @window_x - COLUMNS_BEFORE_SCREEN : NOWHERE
        end
      end
    end
  end
end

# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # Where the window starts, in both modes of the Color. The rules of plan 14, "Three more rules of the window", are
      # of the DMG: here a window does not start late, leaves no gap when it goes off, and starts in the last column of
      # the line with WX = 166. Mealybug's pictures of the CPU CGB C and Gambatte's `window` show it
      # (https://github.com/mattcurrie/mealybug-tearoom-tests,
      # https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests/window).
      class WindowPosition < Ppu::WindowPosition
        LAST_WINDOW_X = 166

        def late_at?(_position) = false

        # Only WX = 0 still puts a pixel of the colour number 0 in the middle of the window.
        def first_column_at?(position) = @window_x.zero? && super

        def gap_at?(_position) = false

        # It never waits for the next line.
        def finish_line(_shown); end

        private

        def find_start_column
          starts = @enabled && @frame_reached && @window_x <= LAST_WINDOW_X

          @start_column = starts ? @window_x - COLUMNS_BEFORE_SCREEN : NOWHERE
        end
      end
    end
  end
end

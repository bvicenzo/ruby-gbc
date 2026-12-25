# frozen_string_literal: true

module Ruby
  module Gbc
    class Ppu
      # Draws the frames, line after line, with the `LineDrawer`. It works late: nobody sees a pixel before the frame
      # ends, so it stays behind the clock until something that changes the picture is about to be written, until the
      # frame ends, or until it is asked whether a line is over, and then catches up (docs/architecture.md, Rendering).
      # It knows from which dot on each write counts.
      class Renderer
        DOTS_PER_LINE = FrameTiming::DOTS_PER_LINE
        VBLANK_LENGTH = (FrameTiming::LINES_PER_FRAME - Picture::HEIGHT) * DOTS_PER_LINE

        # From the start of a line, the dot in which the first pixel leaves the queue. The pictures of Gambatte and
        # Mealybug, and GBMicrotest's `hblank_int_*`, judge it.
        START = FrameTiming::DRAWING_START + 1
        # The first line after the LCD goes on starts later than the others. GBMicrotest's `int_hblank_*` judge it
        # (plan 14, decision 4).
        FIRST_LINE_DELAY = 2

        # A line is compared with WY in the dot in which it starts, and again one dot after the end of a write that may
        # change the answer. Gambatte's `window/arg/late_wy_*` judge both.
        LINE_COMPARED = 0
        DOTS_UNTIL_COMPARED = 1

        # The CPU ends a write to a register in some dot, and most of them count one before it (plan 14, "When a write
        # counts").
        WRITE_SEEN_BEFORE_ITS_END = 1

        # https://gbdev.io/pandocs/LCDC.html#lcdc2--obj-size
        TALL_OBJECTS = Bits::BIT_2

        # The parts are those of a model, which knows how to build them. It draws nothing until `start`.
        def initialize(queue:, object_search:, object_reader:, window:, mixer:)
          @fetcher = queue.fetcher
          @object_search = object_search
          @object_reader = object_reader
          @mixer = mixer
          @window = window
          @line_drawer = LineDrawer.new(queue:, object_search:, object_reader:, window:, mixer:)
          @control = PixelMixer::BACKGROUND_ENABLE
          @line = 0
          @line_start = NEVER
          @compared_at = NEVER
          @finished_line_start = NEVER
          @finished_at = NEVER
        end

        # A frame starts at some dot of the clock, and the others come after it.
        def start(dot)
          @window.restart
          @line = 0
          @line_start = dot
          start_line
        end

        # The same, when it is because the LCD goes on. Nobody sees the first frame, but a program can measure its
        # lines.
        def start_with_lcd(dot)
          start(dot)
          @object_search.skip_line
          @line_drawer.start(@line, dot + START + FIRST_LINE_DELAY)
        end

        def stop
          @line_drawer.start(@line, NEVER)
        end

        # Draws what comes before some dot.
        def catch_up(dot)
          compare_line_again if @compared_at < dot
          draw_until(dot)
        end

        # The same, and looks at the objects whose turn comes before that dot, because OAM is about to change.
        def catch_up_with_search(dot)
          catch_up(dot)
          @object_search.catch_up_before_change(dot)
        end

        # Whether the line that starts in some dot of the clock has been drawn by another dot of it.
        def line_drawn?(line_start, dot)
          catch_up(dot)

          @finished_line_start == line_start && dot >= @finished_at
        end

        # The first dot in which the line that starts in some dot of the clock can end, if nothing else delays it. A
        # write may have made the renderer finish that line already. If not, it is the one that is being drawn.
        def earliest_line_end(line_start)
          @finished_line_start == line_start ? @finished_at : @line_drawer.earliest_end
        end

        # The PPU finds no object after one dot and until another. Whoever says it has made the renderer catch up
        # before.
        def hide_objects(after_dot, until_dot)
          @object_search.hide_objects(after_dot, until_dot)
        end

        # Each of these takes the dot in which the CPU ended a write, draws what comes before the value counts, and
        # changes what the register does. Plan 14 has the table, and what judges each.
        def change_scroll_x(dot, value)
          catch_up(dot - WRITE_SEEN_BEFORE_ITS_END)
          @line_drawer.scroll_x = value
          @fetcher.scroll_x = value
        end

        def change_scroll_y(dot, value)
          catch_up(dot - WRITE_SEEN_BEFORE_ITS_END)
          @fetcher.scroll_y = value
        end

        def change_window_x(dot, value)
          catch_up(dot)
          @line_drawer.window_x_changed_at = dot
          @window.window_x = value
        end

        def change_window_y(dot, value)
          catch_up(dot)
          reach_line(dot)
          @window.window_y = value
          @compared_at = dot + DOTS_UNTIL_COMPARED
        end

        # In the dot before, the screen has the old value and the new one together.
        def change_background_palette(dot, value)
          seen_at = dot - WRITE_SEEN_BEFORE_ITS_END
          catch_up(seen_at - 1)
          @mixer.join_background_palette(value)
          catch_up(seen_at)
          @mixer.background_palette = value
        end

        # The same happens here. `number` says which of the two palettes it is, 0 or 1.
        def change_object_palette(dot, number, value)
          seen_at = dot - WRITE_SEEN_BEFORE_ITS_END
          catch_up(seen_at - 1)
          @mixer.join_object_palette(number, value)
          catch_up(seen_at)
          @mixer.change_object_palette(number, value)
        end

        def change_control(dot, value)
          seen_at = dot - WRITE_SEEN_BEFORE_ITS_END
          catch_up(seen_at - 1)
          turn_layers_off(value)
          catch_up(seen_at)
          reach_line(seen_at)
          @line_drawer.window_goes_off if (@control & ~value & WindowPosition::ENABLE) != 0 # glossary: flag-set
          change_layers(seen_at, value)
          @compared_at = dot + DOTS_UNTIL_COMPARED
          @control = value
        end

        private

        # In two moments a layer goes off a dot before the rest of LCDC counts: when the first pixel of the line is
        # about to come out, and, only for the objects, while one of them is read.
        def turn_layers_off(value)
          first_pixel = @line_drawer.position.zero?
          background = (value & PixelMixer::BACKGROUND_ENABLE) != 0 # glossary: flag-set
          objects = (value & PixelMixer::OBJECTS_ENABLE) != 0 # glossary: flag-set

          @mixer.turn_background_off if first_pixel && !background
          return if objects || !(first_pixel || @object_reader.reading?)

          @mixer.turn_objects_off
          @object_reader.enabled = false
        end

        def change_layers(dot, value)
          @mixer.control = value
          @fetcher.control = value
          @window.control = value
          @object_reader.enabled = (value & PixelMixer::OBJECTS_ENABLE) != 0 # glossary: flag-set
          @object_search.catch_up(dot)
          @object_search.tall = (value & TALL_OBJECTS) != 0 # glossary: flag-set
        end

        def start_line
          @object_search.start(@line, @line_start)
          @line_drawer.start(@line, @line_start + START)
        end

        # The line reaches the window with the registers of that moment, so this comes before a write to one of them.
        def reach_line(dot)
          @window.reach_line(@line) if dot > @line_start + LINE_COMPARED
        end

        # After a write to WY, or to the bit of the window in LCDC.
        def compare_line_again
          dot = @compared_at
          @compared_at = NEVER
          draw_until(dot)
          reach_line(dot)
          @window.compare_line
        end

        def draw_until(dot)
          finish_line while @line_drawer.draw_until(dot)
        end

        def finish_line
          @finished_line_start = @line_start
          @finished_at = @line_drawer.next_dot
          @mixer.finish_line(@line)
          @window.finish_line(@fetcher.window?)
          @line += 1
          @line_start += DOTS_PER_LINE
          if @line == Picture::HEIGHT
            @line = 0
            @line_start += VBLANK_LENGTH
          end
          start_line
        end
      end
    end
  end
end

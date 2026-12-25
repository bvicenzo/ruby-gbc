# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # Draws the frames of the Color, in both of its modes. What differs from the DMG is when each write to a register
      # counts. For SCY, Mealybug's notes say 2 dots later than on the DMG
      # (https://github.com/mattcurrie/mealybug-tearoom-tests/blob/master/the-comprehensive-game-boy-ppu-documentation.md).
      # No document has the others: the numbers started from those of SameBoy (`cgb_conflict_map`,
      # https://github.com/LIJI32/SameBoy/blob/master/Core/sm83_cpu.c), and are the ones with which the pictures of
      # Mealybug for the CPU CGB C and the ROMs of Gambatte pass (plans/26-cgb-palettes-and-attributes.md, decision 3).
      class Renderer < Ppu::Renderer
        # In dots after the one in which the CPU ends the write. The fine scroll, the layers and WX change right in it,
        # and what the fetcher reads with changes a dot later.
        DOTS_UNTIL_FETCHER_CHANGES = 1
        DOTS_UNTIL_WINDOW_Y_CHANGES = 4
        # The line is compared with WY a dot after that, even if the write was to LCDC.
        DOTS_UNTIL_LINE_COMPARED = DOTS_UNTIL_WINDOW_Y_CHANGES + 1

        def change_scroll_x(dot, value)
          catch_up(dot)
          @line_drawer.scroll_x = value
          catch_up(dot + DOTS_UNTIL_FETCHER_CHANGES)
          @fetcher.scroll_x = value
        end

        def change_scroll_y(dot, value)
          catch_up(dot + DOTS_UNTIL_FETCHER_CHANGES)
          @fetcher.scroll_y = value
        end

        def change_window_x(dot, value)
          catch_up(dot)
          @window.window_x = value
        end

        def change_window_y(dot, value)
          changes_at = dot + DOTS_UNTIL_WINDOW_Y_CHANGES
          catch_up(changes_at)
          reach_line(changes_at)
          @window.window_y = value
          @compared_at = dot + DOTS_UNTIL_LINE_COMPARED
        end

        # The old value and the new one are never on the screen together.
        def change_background_palette(dot, value)
          catch_up(dot - WRITE_SEEN_BEFORE_ITS_END)
          @mixer.background_palette = value
        end

        def change_object_palette(dot, number, value)
          catch_up(dot - WRITE_SEEN_BEFORE_ITS_END)
          @mixer.change_object_palette(number, value)
        end

        # The next two are of CGB mode. `place` is that of the colour among the `PaletteMemory::COLOURS`.
        def change_background_colour(dot, place, colour)
          catch_up(dot)
          @mixer.change_background_colour(place, colour)
        end

        def change_object_colour(dot, place, colour)
          catch_up(dot)
          @mixer.change_object_colour(place, colour)
        end

        # The objects are read even when LCDC hides them, so they take their time all the same. No document says so:
        # Gambatte's `sprites` measure it
        # (https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests/sprites).
        def change_control(dot, value)
          catch_up(dot)
          reach_line(dot)
          @mixer.control = value
          @window.control = value
          change_what_is_read(dot, value)
          @compared_at = dot + DOTS_UNTIL_LINE_COMPARED
          @control = value
        end

        private

        # In the dot in between, a read of a tile may go wrong.
        def change_what_is_read(dot, value)
          changes_at = dot + DOTS_UNTIL_FETCHER_CHANGES
          @fetcher.coming_control = value
          catch_up(changes_at)
          @fetcher.control = value
          @object_search.catch_up(changes_at)
          @object_search.tall = (value & TALL_OBJECTS) != 0 # glossary: flag-set
        end
      end
    end
  end
end

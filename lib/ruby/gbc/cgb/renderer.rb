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
        # How many dots after the one in which the CPU ends the write each thing changes: the fine scroll and the layers,
        # what the fetcher reads with, and WY. `line_compared` is when the line is compared with WY again, even if the
        # write was to LCDC. WX changes in the dot itself at both speeds. Those of the double speed are the ones with
        # which most of Gambatte's ROMs pass (plans/28-double-speed.md, decision 6).
        Delays = Data.define(:layers, :fetcher, :window_y, :line_compared)
        AT_NORMAL_SPEED = Delays.new(layers: 0, fetcher: 1, window_y: 4, line_compared: 5)
        AT_DOUBLE_SPEED = Delays.new(layers: -1, fetcher: 0, window_y: 1, line_compared: 2)

        # The PPU still finds objects in the first dots of an OAM DMA, and we do the same in the pause. Gambatte's `oamdma/late_sp00x_2` and
        # `late_sp02x_2` see it.
        DOTS_UNTIL_OBJECTS_ARE_HIDDEN = 2

        def initialize(...)
          super
          speed_changed(double: false)
        end

        def speed_changed(double:)
          @delays = double ? AT_DOUBLE_SPEED : AT_NORMAL_SPEED
        end

        def hide_objects(after_dot, until_dot)
          super(after_dot + DOTS_UNTIL_OBJECTS_ARE_HIDDEN, until_dot)
        end

        # The PPU cannot reach OAM in the pause of a change of speed that began in mode 2.
        def hide_objects_in_pause(after_dot, until_dot)
          @object_search.hide_objects_in_pause(after_dot + DOTS_UNTIL_OBJECTS_ARE_HIDDEN, until_dot)
        end

        def change_scroll_x(dot, value)
          catch_up(dot + @delays.layers)
          @line_drawer.scroll_x = value
          catch_up(dot + @delays.fetcher)
          @fetcher.scroll_x = value
        end

        def change_scroll_y(dot, value)
          catch_up(dot + @delays.fetcher)
          @fetcher.scroll_y = value
        end

        def change_window_x(dot, value)
          catch_up(dot)
          @window.window_x = value
        end

        def change_window_y(dot, value)
          changes_at = dot + @delays.window_y
          catch_up(changes_at)
          reach_line(changes_at)
          @window.window_y = value
          @compared_at = dot + @delays.line_compared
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

        # The PPU cannot reach the colours in the pause of a change of speed.
        def hide_colours(dot)
          catch_up(dot)
          @mixer.hide_colours
        end

        def show_colours(dot)
          catch_up(dot)
          @mixer.show_colours
        end

        # The objects are read even when LCDC hides them, so they take their time all the same. No document says so:
        # Gambatte's `sprites` measure it
        # (https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests/sprites).
        def change_control(dot, value)
          changes_at = dot + @delays.layers
          catch_up(changes_at)
          reach_line(changes_at)
          @mixer.control = value
          @window.control = value
          change_what_is_read(dot + @delays.fetcher, value)
          @compared_at = dot + @delays.line_compared
          @control = value
        end

        private

        # In the dot in between, a read of a tile may go wrong.
        def change_what_is_read(changes_at, value)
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

# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Browser
        # Chooses a game with the buttons of the console: up and down go to the next one, left and right to the next
        # page, and A or Start choose.
        class Menu
          # There is at least one game, and `focus` is the place of the one where the cursor starts. The presses come
          # from outside because they last longer than a menu: a button that is still held from before is not pressed
          # again.
          def initialize(roms:, preview:, presses:, focus: 0)
            @roms = roms
            @preview = preview
            @presses = presses
            @screen = Screen.new
            @cursor = Screens::Cursor.new(size: roms.size, rows: Screen::LIST_ROWS, focus:)
            @preview.focus(rom_in_focus)
          end

          # To be asked once in each frame, with the buttons that are held. The game that was chosen, or nil.
          def choice(buttons)
            pressed = @presses.pressed(buttons)
            move(pressed)
            @preview.tick

            rom_in_focus if pressed.anybits?(Screens::Choices::CHOOSE)
          end

          # To be told when the console or the colours of the games may have changed.
          def look_again = @preview.focus(rom_in_focus)

          def picture
            @screen.list(roms: @roms, cursor: @cursor, preview: @preview.frame_buffer, problem: @preview.problem)
          end

          private

          def rom_in_focus = @roms.fetch(@cursor.focus)

          def move(pressed)
            before = @cursor.focus
            @cursor.move(-1) if pressed.anybits?(Joypad::UP)
            @cursor.move(1) if pressed.anybits?(Joypad::DOWN)
            @cursor.move_pages(-1) if pressed.anybits?(Joypad::LEFT)
            @cursor.move_pages(1) if pressed.anybits?(Joypad::RIGHT)

            @preview.focus(rom_in_focus) unless @cursor.focus == before
          end
        end
      end
    end
  end
end

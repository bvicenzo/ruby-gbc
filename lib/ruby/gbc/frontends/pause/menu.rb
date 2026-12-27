# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Pause
        # The menu. It only says what was chosen, and somebody else does it, except for the entries that open a screen
        # of their own.
        class Menu
          LABELS = {
            resume: 'RESUME',
            save_state: 'SAVE STATE',
            load_state: 'LOAD STATE',
            settings: 'SETTINGS',
            controls: 'CONTROLS',
            restart: 'START AGAIN',
            back_to_list: 'BACK TO LIST',
            quit: 'QUIT'
          }.freeze
          TITLE = 'MENU'

          # `entries` are some of LABELS, those that are `unavailable` cannot be chosen, and `background` is the picture
          # that was there before, as large as a Screens::Canvas. `presses` is a Screens::ButtonPresses. `screens` has,
          # for some of the entries, what makes their screens. These answer `picture`, `choice(pressed)`, which gives
          # Screens::Choices::BACK, the entry when it was settled, or nil, and `listening?`, whether it waits for any
          # key at all. One that does answers `stop_listening` too.
          def initialize(entries:, background:, presses:, screens: {}, unavailable: [])
            @presses = presses
            @screens = screens
            @choices = Screens::Choices.new(entries, unavailable:)
            @background = Screens::Shade.darken(background)
            @own_screen = Screen.new
            @open_screen = nil
          end

          # One frame of it. Gives the entry that was chosen, `:resume` when who plays closed it, or nil.
          def show_in(window)
            was_listening = listening?
            entry = choice(window.buttons)
            return entry if entry

            window.present_menu(picture, listening: was_listening)
            return unless window.menu_asked?
            return :resume unless was_listening

            @open_screen.stop_listening
          end

          # To be asked once in each frame, with the buttons that are held. The entry that was chosen, or nil.
          def choice(buttons)
            pressed = @presses.pressed(buttons)
            return choice_in_screen(pressed) if @open_screen

            entry = @choices.choice(pressed)
            return :resume if entry == Screens::Choices::BACK
            return entry unless @screens.has_key?(entry)

            @open_screen = @screens.fetch(entry).call
            nil
          end

          def picture
            return @open_screen.picture if @open_screen

            @own_screen.menu(background: @background, title: TITLE, choices: @choices, labels: LABELS)
          end

          private

          def listening? = !@open_screen.nil? && @open_screen.listening?

          # Back from a screen is the menu again, on the same entry.
          def choice_in_screen(pressed)
            chosen = @open_screen.choice(pressed)
            return chosen unless chosen == Screens::Choices::BACK

            @open_screen = nil
          end
        end
      end
    end
  end
end

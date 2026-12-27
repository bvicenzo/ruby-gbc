# frozen_string_literal: true

require_relative '../frontends/browser'
require_relative '../frontends/pause'
require_relative '../frontends/settings'
require_relative 'game_in_window'

module Ruby
  module Gbc
    class CommandLine
      # The list of the games of a folder in a window: who plays chooses one, plays it, and comes back to the list.
      class Browser
        # What the menu over the list has.
        MENU = %i[resume settings controls quit].freeze

        # `new_game` makes the Game of a path, and `new_preview` the one for its preview. `play_options` are those of
        # GameInWindow. Their `messages` get what went wrong with a game too, and the window also says it.
        def initialize(folder:, window:, new_game:, new_preview:, play_options:)
          @folder = folder
          @window = window
          @new_game = new_game
          @play_options = play_options
          @messages = play_options.fetch(:messages)
          @preferences = play_options.fetch(:preferences)
          @list = Frontends::Browser::RomList.new(folder)
          files = Frontends::Browser::PreviewFiles.new(messages: @messages)
          @preview = Frontends::Browser::Preview.new(new_game: new_preview, files:)
          @presses = Frontends::Screens::ButtonPresses.new
        end

        # Until who plays wants out of the list, or closes the window. Raises Ruby's own SystemCallError when the folder
        # cannot be read, or when the window was closed and the save of the game cannot be written.
        def run
          played = nil
          until @window.shut?
            @window.show_menu
            # What is held since before the menu was not pressed in it.
            @presses.pressed(@window.buttons)
            played = choice(list(played))
            return unless played

            play(played)
          end
        end

        private

        # The folder is read again each time, because playing leaves saves and states. The cursor goes to the game that
        # was `played`.
        def list(played)
          roms = @list.roms
          return Frontends::Browser::EmptyMenu.new(@folder) if roms.empty?

          focus = roms.index { |rom| rom.path == played&.path } || 0
          Frontends::Browser::Menu.new(roms:, preview: @preview, presses: @presses, focus:)
        end

        # The game that was chosen, or nil. The menu opens over the list too.
        def choice(list)
          until @window.closed?
            rom = list.choice(@window.buttons)
            return rom if rom

            @window.present_menu(list.picture)
            next unless @window.menu_asked?
            return quit if choice_in_menu(list.picture) == :quit

            list.look_again
          end
        end

        def quit
          @window.shut
          nil
        end

        # `:quit`, `:resume`, or nil when the window was closed.
        def choice_in_menu(background)
          menu = pause_menu(background)
          until @window.closed?
            entry = menu.show_in(@window)
            break if entry
          end
          problem = @preferences.save
          @window.say(problem) if problem
          entry
        end

        def pause_menu(background)
          screens = Frontends::Settings.screens(preferences: @preferences, window: @window, presses: @presses)

          Frontends::Pause::Menu.new(
            entries: MENU,
            background: Frontends::Screens::Shade.darken(background),
            presses: @presses,
            screens:
          )
        end

        # Once the window is closed it cannot say anything, and the failure is that of the program.
        def play(rom)
          GameInWindow.new(@new_game.call(rom.path), **@play_options).play_in(@window, ways_out: %i[back_to_list quit])
        rescue Gbc::Error, SystemCallError => error
          raise if @window.shut?

          sentence = ErrorSentence.of(error)
          @messages.puts "#{rom.name}: #{sentence}"
          @window.say(sentence)
        end
      end
    end
  end
end

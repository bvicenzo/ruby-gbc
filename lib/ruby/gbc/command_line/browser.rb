# frozen_string_literal: true

require_relative '../frontends/browser'
require_relative '../frontends/pause'
require_relative 'game_in_window'

module Ruby
  module Gbc
    class CommandLine
      # The list of the games of a folder in a window: who plays chooses one, plays it, and comes back to the list.
      class Browser
        # What the menu over the list has.
        MENU = %i[resume quit].freeze

        # `new_game` makes the Game of a path, and `new_preview` the one for its preview. `play_options` are those of
        # GameInWindow. Their `messages` get what went wrong with a game too, and the window also says it.
        def initialize(folder:, window:, new_game:, new_preview:, play_options:)
          @folder = folder
          @window = window
          @new_game = new_game
          @play_options = play_options
          @messages = play_options.fetch(:messages)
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
          loop do
            rom = choice_in(list)
            return rom unless rom == :menu

            next unless choice_in(pause_menu(list.picture)) == :quit

            @window.shut
            return
          end
        end

        # What was chosen, `:menu` when who plays asked for the menu, or to close it, or nil when they want out.
        def choice_in(menu)
          until @window.closed?
            chosen = menu.choice(@window.buttons)
            return chosen if chosen

            @window.present_menu(menu.picture)
            return :menu if @window.menu_asked?
          end
        end

        def pause_menu(background)
          Frontends::Pause::Menu.new(entries: MENU, background:, presses: @presses)
        end

        # Once the window is closed it cannot say anything, and the failure is that of the program.
        def play(rom)
          GameInWindow.new(@new_game.call(rom.path), **@play_options).play_in(@window, ways_out: %i[back_to_list quit])
        rescue Gbc::Error, SystemCallError => error
          raise if @window.shut?

          sentence = ErrorSentence.of(error)
          @messages.puts "#{rom.title}: #{sentence}"
          @window.say(sentence)
        end
      end
    end
  end
end

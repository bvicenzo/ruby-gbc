# frozen_string_literal: true

require_relative '../frontends/driver'
require_relative '../frontends/pausable'
require_relative '../frontends/screenshots'
require_relative '../saves'

module Ruby
  module Gbc
    class CommandLine
      # A game that is ready to be played in a window, with its save, its states and its menu.
      class GameInWindow
        MENU = %i[resume save_state load_state restart].freeze

        # `game` is a Game, `jit` a Frontends::Jit, and `messages` gets what goes wrong with the save while it plays.
        # All the files are read here, so whatever is wrong with them is known before the window shows anything. Raises
        # a Gbc::Error, or Ruby's own SystemCallError.
        def initialize(game, jit:, colour_correction:, messages:)
          @game = game
          @jit = jit
          # The original has a screen of its own, with greys and nothing to correct.
          @corrected = colour_correction && game.model != Dmg
          @messages = messages
          @screenshots = Frontends::Screenshots.new(name: File.basename(game.rom_path, '.*'))
          turn_on
        end

        # Until who plays wants out. `ways_out` are the entries of the menu for that. To start again is to turn the
        # console off and on. Raises Ruby's own SystemCallError when the save cannot be written at the end.
        def play_in(window, ways_out:)
          turn_on while play_once(window, ways_out) == :restart
        end

        private

        # The format comes before the console (`Saves::StateFormat#initialize`).
        def turn_on
          directory = Saves::Directory.new
          @format ||= Saves::StateFormat.new(cartridge: @game.cartridge, model: @game.model)
          @console = @game.console
          @battery_keeper = battery_keeper(directory.path_for(@game.rom_path))
          files = Saves::StateFiles.new(directory:, rom_path: @game.rom_path)
          @state_slots = Saves::StateSlots
            .new(console: @console, format: @format, files:, battery_keeper: @battery_keeper)
          @state_pictures = Saves::StatePictures.new(format: @format, files:, new_console: @game.method(:console))
        end

        def battery_keeper(path)
          return Saves::NoBattery unless @console.battery_ram

          Saves::BatteryKeeper.open(@console, path:, messages: @messages, time: Saves::TimeOfDay)
        end

        # Gives what the menu said that comes next, if it did.
        def play_once(window, ways_out)
          window.show_game(screenshots: @screenshots, state_slots: @state_slots, corrected: @corrected)
          entries = MENU + ways_out
          frontend = Frontends::Pausable
            .new(window, state_slots: @state_slots, state_pictures: @state_pictures, entries:)
          Frontends::Driver.new(console: @console, frontend:, jit: @jit, follower: @battery_keeper).run

          frontend.what_next
        end
      end
    end
  end
end

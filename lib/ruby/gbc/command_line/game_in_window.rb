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
        MENU = %i[resume save_state load_state settings controls restart].freeze

        # `game` is a Game, `jit` a Frontends::Jit, `preferences` the Preferences, and `messages` gets what goes wrong
        # with the save while it plays.
        # All the files are read here, so whatever is wrong with them is known before the window shows anything. Raises
        # a Gbc::Error, or Ruby's own SystemCallError.
        def initialize(game, jit:, preferences:, messages:)
          @game = game
          @jit = jit
          @preferences = preferences
          @messages = messages
          @screenshots = Frontends::Screenshots.new(name: File.basename(game.rom_path, '.*'))
          turn_on
        end

        # Until who plays wants out. `ways_out` are the entries of the menu for that. To start again is to turn the
        # console off and on. When the save cannot be written, the menu does not take the game away: it goes on, and the
        # window says why. If the window was closed, or the key to quit was pressed, this raises Ruby's own
        # SystemCallError.
        def play_in(window, ways_out:)
          loop do
            what_next = play_once(window, ways_out)
            return unless %i[restart go_on].include?(what_next)

            turn_on if what_next == :restart
          end
        end

        private

        # The format comes before the console (`Saves::StateFormat#initialize`).
        def turn_on
          directory = Saves::Directory.new
          @format ||= Saves::StateFormat.new(cartridge: @game.cartridge, model: @game.model)
          @console = @game.console
          @battery_keeper = battery_keeper(directory.path_for(@game.rom_path))
          slot = @state_slots&.current
          files = Saves::StateFiles.new(directory:, rom_path: @game.rom_path)
          @state_slots = Saves::StateSlots
            .new(console: @console, format: @format, files:, battery_keeper: @battery_keeper)
          @state_slots.choose(slot) if slot
          @state_pictures = Saves::StatePictures.new(format: @format, files:, new_console: @game.method(:console))
        end

        def battery_keeper(path)
          return Saves::NoBattery unless @console.battery_ram

          Saves::BatteryKeeper.open(@console, path:, messages: @messages, time: Saves::TimeOfDay)
        end

        # Gives what the menu said that comes next, if it did, or `:go_on` when that would lose the save.
        def play_once(window, ways_out)
          window.show_game(screenshots: @screenshots, state_slots: @state_slots, of_the_color: @game.model != Dmg)
          frontend = pausable(window, MENU + ways_out)
          Frontends::Driver.new(console: @console, frontend:, jit: @jit, follower: @battery_keeper).run

          frontend.what_next
        rescue SystemCallError => error
          raise unless frontend&.what_next

          sentence = ErrorSentence.of(error)
          @messages.puts sentence
          window.say(sentence)
          :go_on
        end

        def pausable(window, entries)
          Frontends::Pausable.new(
            window,
            state_slots: @state_slots,
            state_pictures: @state_pictures,
            preferences: @preferences,
            entries:
          )
        end
      end
    end
  end
end

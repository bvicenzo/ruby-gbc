# frozen_string_literal: true

module Ruby
  module Gbc
    module Saves
      # Saves the states of the game that is being played, and takes it back to them. It does what who plays asks for,
      # in the slot that is chosen, and answers with a few words, that fit in a small window. Nothing that goes wrong
      # ends the game.
      class StateSlots
        FIRST_SLOT = 0

        # The slot that is chosen, a number.
        attr_reader :current

        # `format` is a StateFormat, and `files` the StateFiles of the game. `battery_keeper` is a BatteryKeeper or
        # NoBattery, and `time` answers `timestamp`. The game starts in the slot that was written last.
        def initialize(console:, format:, files:, battery_keeper:, time: TimeOfDay)
          @console = console
          @format = format
          @files = files
          @battery_keeper = battery_keeper
          @time = time
          @current = files.last_written || FIRST_SLOT
        end

        # It takes the place of what the slot had.
        def save
          return 'the game did not start yet' if @console.booting?

          @battery_keeper.catch_up
          @files.write(@current, @format.encode(@console, saved_at: @time.timestamp))
          "slot #{@current}: saved"
        rescue SystemCallError => error
          "slot #{@current}: #{ErrorSentence.reason(error)}"
        end

        def load
          bytes = @files.read(@current)
          return "slot #{@current}: empty" unless bytes

          @battery_keeper.went_back(@format.restore(@console, bytes))
          "slot #{@current}: loaded"
        rescue InvalidState => error
          "slot #{@current}: #{error.message}"
        rescue SystemCallError => error
          "slot #{@current}: #{ErrorSentence.reason(error)}"
        end

        def choose_next = choose(@current + 1)

        def choose_previous = choose(@current - 1)

        # After the last comes the first.
        def choose(slot)
          @current = slot % StateFiles::SLOTS
          "slot #{@current}"
        end

        def all = [*0...StateFiles::SLOTS]

        # Those that have a state.
        def written = @files.written
      end
    end
  end
end

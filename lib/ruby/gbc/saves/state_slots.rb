# frozen_string_literal: true

module Ruby
  module Gbc
    module Saves
      # Saves the states of the game that is being played, and takes it back to them. It does what who plays asks for,
      # in the slot that is chosen, and answers with a few words, that fit in a small window. Nothing that goes wrong
      # ends the game.
      class StateSlots
        FIRST_SLOT = 0

        # `format` is a StateFormat, and `files` the StateFiles of the game. `battery_keeper` is a BatteryKeeper or
        # NoBattery, and `time` answers `timestamp`. The game starts in the slot that was written last.
        def initialize(console:, format:, files:, battery_keeper:, time: TimeOfDay)
          @console = console
          @format = format
          @files = files
          @battery_keeper = battery_keeper
          @time = time
          @slot = files.last_written || FIRST_SLOT
        end

        # It takes the place of what the slot had.
        def save
          return 'the game did not start yet' if @console.booting?

          @battery_keeper.catch_up
          @files.write(@slot, @format.encode(@console, saved_at: @time.timestamp))
          "slot #{@slot}: saved"
        rescue SystemCallError => error
          "slot #{@slot}: #{ErrorSentence.reason(error)}"
        end

        def load
          bytes = @files.read(@slot)
          return "slot #{@slot}: empty" unless bytes

          @battery_keeper.went_back(@format.restore(@console, bytes))
          "slot #{@slot}: loaded"
        rescue InvalidState => error
          "slot #{@slot}: #{error.message}"
        rescue SystemCallError => error
          "slot #{@slot}: #{ErrorSentence.reason(error)}"
        end

        def choose_next = choose(@slot + 1)

        def choose_previous = choose(@slot - 1)

        private

        # After the last comes the first.
        def choose(slot)
          @slot = slot % StateFiles::SLOTS
          "slot #{@slot}"
        end
      end
    end
  end
end

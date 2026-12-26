# frozen_string_literal: true

module Ruby
  module Gbc
    module Saves
      # Does the work of the battery of a cartridge: gives the console the RAM and the clock of the last time, and keeps
      # them in a file while the game is played and when it ends.
      class BatteryKeeper
        # How often it looks at the RAM: a second of the game.
        FRAMES_BETWEEN_LOOKS = 60
        # For how long the RAM may change without being written: 10 seconds.
        LOOKS_WITHOUT_WRITING = 10
        # Of a clock that starts now, or of a state: the file has to be written, even if the game changes nothing.
        NOTHING_KEPT = nil

        # That of a console whose cartridge has a battery, with what the file at `path` has already given back. `time`
        # is what the clock of the cartridge goes by while the game is closed. Raises what `load` raises.
        def self.open(console, path:, messages:, time:)
          clock = console.real_time_clock
          clock_record = clock ? ClockRecord.new(clock:, time:) : NoClockRecord

          new(console:, file: BatteryFile.new(path), messages:, clock_record:).tap(&:load)
        end

        # `messages` answers `puts`. `clock_record` is a `ClockRecord` when the cartridge has a clock.
        def initialize(console:, file:, messages:, clock_record: NoClockRecord)
          @console = console
          @file = file
          @messages = messages
          @clock_record = clock_record
          @last_seen = @last_kept = state
          @frames = 0
          @looks_waiting = 0
          @failing = false
        end

        # Before the game starts. Raises InvalidSave, or Ruby's own SystemCallError when the save could not be written.
        def load
          size = @console.battery_ram.size
          kept = @file.read(size:, clock_sizes: @clock_record.sizes)
          @file.ensure_writable
          put_back(kept, size) if kept

          @last_seen = state
          @last_kept = @clock_record.starts_now? ? NOTHING_KEPT : @last_seen
        end

        # A game takes several frames to save. So the save is written when nothing has changed since the last look. Some
        # games use this RAM all the time for other things too, and it never rests: then it is written now and then.
        def frame_ended
          @clock_record.catch_up
          @frames += 1
          look if (@frames % FRAMES_BETWEEN_LOOKS).zero?
        end

        # Puts the clock at the time that it should show, though no frame ran, as in a window that is paused.
        def catch_up = @clock_record.catch_up

        # The console went back to a state that was saved at some time. The file is then of another moment, so it is
        # written again even if the RAM is equal.
        def went_back(saved_at)
          @clock_record.went_back(@console.real_time_clock, saved_at)
          @last_kept = NOTHING_KEPT
        end

        # When the game ends, whatever the RAM has, as when somebody turns the console off. Raises Ruby's own
        # SystemCallError when it cannot be written.
        #
        # A game that changed nothing does not write its save again: somebody may have played with the same file
        # meanwhile, and this would take that away.
        def finish
          @clock_record.catch_up
          last_state = state

          keep(last_state) if last_state != @last_kept || @clock_record.must_be_written_at_end?
        end

        private

        def put_back(kept, size)
          @console.battery_ram = kept.first(size)
          @clock_record.load(kept.drop(size))
        end

        # What the game may have changed. The time that passes is not in it: the clock of the computer knows it too.
        def state = [@console.battery_ram, @clock_record.times_set]

        def look
          state_now = state
          at_rest = state_now == @last_seen
          @last_seen = state_now
          return @looks_waiting = 0 if state_now == @last_kept

          @looks_waiting += 1
          try_to_keep(state_now) if at_rest || @looks_waiting >= LOOKS_WITHOUT_WRITING
        end

        def keep(state_now)
          @file.write(state_now.first + @clock_record.bytes)
          @last_kept = state_now
          @looks_waiting = 0
          @failing = false
        end

        # A disk that is full does not end the game. The next look tries again, and says nothing more until it works.
        def try_to_keep(state_now)
          keep(state_now)
        rescue SystemCallError => error
          @messages.puts "the game could not be saved in #{@file.path}: #{ErrorSentence.reason(error)}" unless @failing
          @failing = true
        end
      end
    end
  end
end

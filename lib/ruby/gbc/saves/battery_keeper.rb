# frozen_string_literal: true

module Ruby
  module Gbc
    module Saves
      # Does the work of the battery of a cartridge: gives the console the RAM of the last time, and keeps it in a file
      # while the game is played and when it ends.
      class BatteryKeeper
        # How often it looks at the RAM: a second of the game.
        FRAMES_BETWEEN_LOOKS = 60
        # For how long the RAM may change without being written: 10 seconds.
        LOOKS_WITHOUT_WRITING = 10

        # `messages` answers `puts`.
        def initialize(console:, file:, messages:)
          @console = console
          @file = file
          @messages = messages
          @last_seen = @last_kept = console.battery_ram
          @frames = 0
          @looks_waiting = 0
          @failing = false
        end

        # Before the game starts. Raises InvalidSave, or Ruby's own SystemCallError when the save could not be written.
        def load
          kept = @file.read(size: @last_kept.size)
          @file.ensure_writable
          return unless kept

          @console.battery_ram = kept
          @last_seen = @last_kept = kept
        end

        # A game takes several frames to save. So the RAM is written when it has not changed since the last look. Some
        # games use this RAM all the time for other things too, and it never rests: then it is written now and then.
        def frame_ended
          @frames += 1
          look if (@frames % FRAMES_BETWEEN_LOOKS).zero?
        end

        # When the game ends, whatever the RAM has, as when somebody turns the console off. Raises Ruby's own
        # SystemCallError when it cannot be written.
        def finish = keep(@console.battery_ram)

        private

        def look
          ram = @console.battery_ram
          at_rest = ram == @last_seen
          @last_seen = ram
          return @looks_waiting = 0 if ram == @last_kept

          @looks_waiting += 1
          try_to_keep(ram) if at_rest || @looks_waiting >= LOOKS_WITHOUT_WRITING
        end

        def keep(ram)
          return if ram == @last_kept

          @file.write(ram)
          @last_kept = ram
          @looks_waiting = 0
          @failing = false
        end

        # A disk that is full does not end the game. The next look tries again, and says nothing more until it works.
        def try_to_keep(ram)
          keep(ram)
        rescue SystemCallError => error
          @messages.puts "the game could not be saved in #{@file.path}: #{error.class.new.message}" unless @failing
          @failing = true
        end
      end
    end
  end
end

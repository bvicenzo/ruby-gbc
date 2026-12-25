# frozen_string_literal: true

module Ruby
  module Gbc
    module Saves
      # Does the work of the battery of a cartridge: gives the console the RAM of the last time, and keeps it in a file
      # while the game is played and when it ends.
      class BatteryKeeper
        # How often it looks at the RAM: a second of the game.
        FRAMES_BETWEEN_LOOKS = 60

        # `messages` answers `puts`.
        def initialize(console:, file:, messages:)
          @console = console
          @file = file
          @messages = messages
          @last_seen = @last_kept = console.battery_ram
          @frames = 0
          @warned = false
        end

        # Before the game starts. Raises InvalidSave.
        def load
          kept = @file.read(size: @last_kept.size)
          return unless kept

          @console.battery_ram = kept
          @last_seen = @last_kept = kept
        end

        # A game takes several frames to save, and some use this RAM all the time for other things. So the RAM is only
        # written when it has not changed since the last look.
        def frame_ended
          @frames += 1
          return unless (@frames % FRAMES_BETWEEN_LOOKS).zero?

          ram = @console.battery_ram
          at_rest = ram == @last_seen
          @last_seen = ram
          try_to_keep(ram) if at_rest
        end

        # When the game ends, whatever the RAM has. Raises Ruby's own SystemCallError when it cannot be written.
        def finish = keep(@console.battery_ram)

        private

        def keep(ram)
          return if ram == @last_kept

          @file.write(ram)
          @last_kept = ram
        end

        # A disk that is full does not end the game. The next look tries again, but says nothing more.
        def try_to_keep(ram)
          keep(ram)
        rescue SystemCallError => error
          @messages.puts "the game could not be saved: #{error.class.new.message}" unless @warned
          @warned = true
        end
      end
    end
  end
end

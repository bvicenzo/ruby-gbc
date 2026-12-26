# frozen_string_literal: true

module Ruby
  module Gbc
    module Saves
      # The pictures of the states of a game. Each is what the state itself has: it is loaded in a console that nobody
      # plays.
      class StatePictures
        # `new_console` makes a console like the one that is played.
        def initialize(format:, files:, new_console:)
          @format = format
          @files = files
          @new_console = new_console
        end

        # Or nil, when the slot is empty or its state cannot be used.
        def picture_of(slot)
          bytes = @files.read(slot)
          return unless bytes

          @console ||= @new_console.call
          @format.restore(@console, bytes)
          @console.frame_buffer
        rescue InvalidState, SystemCallError
          nil
        end
      end
    end
  end
end

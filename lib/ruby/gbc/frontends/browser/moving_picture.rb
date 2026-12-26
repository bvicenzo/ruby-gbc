# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Browser
        # Finds out when a game that is left alone has something to show. It counts the different pictures of each
        # second. A title that blinks has only a few, however often it changes, and a demonstration has many. The method
        # and the numbers are those of ruby-nes; with the games of the user it finds the first moving picture after 6 to
        # 27 seconds.
        class MovingPicture
          # A second of the game.
          FRAMES_COUNTED = 60
          ENOUGH_PICTURES = 30
          # After a minute, whatever there is will do.
          PATIENCE = 60 * FRAMES_COUNTED

          def initialize
            @frames = 0
            @pictures = {}
            @found = false
          end

          def found? = @found

          # To be told of each frame.
          def look_at(frame_buffer)
            @pictures[frame_buffer.hash] = true
            @frames += 1
            return unless (@frames % FRAMES_COUNTED).zero?

            @found ||= @pictures.size >= ENOUGH_PICTURES || @frames >= PATIENCE
            @pictures.clear
          end
        end
      end
    end
  end
end

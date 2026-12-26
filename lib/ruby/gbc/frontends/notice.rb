# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      # A sentence that stays on the screen for a while, such as what came of a key.
      class Notice
        # Two seconds of the game.
        FRAMES = 120

        def initialize
          @text = nil
          @frames_left = 0
        end

        # It takes the place of the one that was there.
        def show(text)
          @text = text
          @frames_left = FRAMES
        end

        # What to draw in the frame that comes, or nil. To be asked once in each.
        def next_text
          return if @frames_left.zero?

          @frames_left -= 1
          @text
        end
      end
    end
  end
end

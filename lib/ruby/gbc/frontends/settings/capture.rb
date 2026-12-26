# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Settings
        # Waits for the key or the button that an action should have from now on. It gives up after a while, so that
        # nobody gets stuck in it without a keyboard.
        class Capture
          SECONDS = 5
          # About those of the console in a second.
          FRAMES_PER_SECOND = 60
          # What `heard` gives when the time is over.
          NOTHING = :nothing

          attr_reader :action

          def initialize(action)
            @action = action
            @frames_left = SECONDS * FRAMES_PER_SECOND
          end

          # To be told once in each frame of the inputs that are pressed in it. The first of them, NOTHING, or nil while
          # there is still time.
          def heard(inputs)
            @frames_left -= 1

            inputs.first || (NOTHING if @frames_left.zero?)
          end

          def seconds_left = @frames_left.ceildiv(FRAMES_PER_SECOND)
        end
      end
    end
  end
end

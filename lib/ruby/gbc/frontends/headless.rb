# frozen_string_literal: true

require_relative 'frame_digest'

module Ruby
  module Gbc
    module Frontends
      # Plays with no window: a number of frames, with the buttons of a script. What it leaves is the last picture and
      # the digest of all of them.
      class Headless
        # The picture of the last frame, or nil before the first.
        attr_reader :last_frame

        def initialize(frames:, script:)
          @frames = frames
          @script = script
          @presented = 0
          @digest = FrameDigest.new
          @last_frame = nil
        end

        def closed? = @presented >= @frames

        def paused? = false

        def buttons = @script.buttons_at(@presented)

        def present(frame_buffer)
          @digest.add(frame_buffer)
          @last_frame = frame_buffer
          @presented += 1
        end

        def digest = @digest.to_s
      end
    end
  end
end

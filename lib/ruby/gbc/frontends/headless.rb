# frozen_string_literal: true

require_relative 'run_digest'

module Ruby
  module Gbc
    module Frontends
      # Plays with no window: a number of frames, with the buttons of a script. What it leaves is the last picture, the
      # digest of all of them, and that of all the sound.
      # It can also hand the sound to a recording.
      class Headless
        # The picture of the last frame, or nil before the first.
        attr_reader :last_frame

        # `recording` answers `add(samples)`, or is nil.
        def initialize(frames:, script:, recording: nil)
          @frames = frames
          @script = script
          @recording = recording
          @presented = 0
          @digest = RunDigest.new
          @sound_digest = RunDigest.new
          @last_frame = nil
        end

        def closed? = @presented >= @frames

        def paused? = false

        def buttons = @script.buttons_at(@presented)

        def play(samples)
          @sound_digest.add(samples)
          @recording&.add(samples)
        end

        def present(frame_buffer)
          @digest.add(frame_buffer)
          @last_frame = frame_buffer
          @presented += 1
        end

        # Of the pictures.
        def digest = @digest.to_s

        def sound_digest = @sound_digest.to_s
      end
    end
  end
end

# frozen_string_literal: true

require 'delegate'

module FrameBenchmark
  # A frontend that also looks at the clock. The driver asks for the buttons right before each frame, and hands the
  # sound and the picture over right after it, so what the other frontend does with them is not part of the time.
  class TimedFrontend < SimpleDelegator
    # How long each frame took.
    attr_reader :frame_seconds

    def initialize(frontend, clock:)
      super(frontend)
      @clock = clock
      @frame_seconds = []
    end

    def buttons = super.tap { @start = @clock.call }

    def play(samples)
      end_frame
      super
    end

    def present(frame_buffer)
      end_frame
      super
    end

    private

    # Only the first of the two ends the frame.
    def end_frame
      return unless @start

      @frame_seconds << (@clock.call - @start)
      @start = nil
    end
  end
end

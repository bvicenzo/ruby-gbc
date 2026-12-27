# frozen_string_literal: true

module FrameBenchmark
  # A frontend that also looks at the clock. The driver asks for the buttons right before each frame, and hands the
  # sound and the picture over right after it, so what the other frontend does with them is not part of the time.
  class TimedFrontend
    # How long each frame took.
    attr_reader :frame_seconds

    def initialize(frontend, clock:)
      @frontend = frontend
      @clock = clock
      @frame_seconds = []
    end

    def closed? = @frontend.closed?

    def paused? = @frontend.paused?

    def buttons
      buttons = @frontend.buttons
      @start = @clock.call

      buttons
    end

    def play(samples)
      end_frame
      @frontend.play(samples)
    end

    def present(frame_buffer)
      end_frame
      @frontend.present(frame_buffer)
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

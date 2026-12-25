# frozen_string_literal: true

require 'delegate'

module FrameBenchmark
  # A frontend that also looks at the clock. The driver asks for the buttons right before each frame, and hands the
  # picture over right after it, so what the other frontend does with the picture is not part of the time.
  class TimedFrontend < SimpleDelegator
    # How long each frame took.
    attr_reader :frame_seconds

    def initialize(frontend, clock:)
      super(frontend)
      @clock = clock
      @frame_seconds = []
    end

    def buttons = super.tap { @start = @clock.call }

    def present(frame_buffer)
      @frame_seconds << (@clock.call - @start)
      super
    end
  end
end

# frozen_string_literal: true

module FrameBenchmark
  # A frontend that does nothing with the pictures nor with the sound, so that the profile only has the emulator in it,
  # and that starts the profiler when the warm-up is over.
  class ProfiledFrontend
    def initialize(workload, collector:)
      @workload = workload
      @script = workload.script
      @collector = collector
      @presented = 0
    end

    def closed? = @presented >= @workload.frames

    def paused? = false

    def buttons = @script.buttons_at(@presented)

    def play(_samples) = nil

    def present(_frame_buffer)
      @presented += 1
      @collector.start if @presented == @workload.warm_up_frames
    end
  end
end

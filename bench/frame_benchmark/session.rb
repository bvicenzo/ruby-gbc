# frozen_string_literal: true

module FrameBenchmark
  # What a process does to measure: plays the workload as the emulator plays a game with no window, and takes the times.
  class Session
    def initialize(workload, clock: BenchmarkTools::CLOCK)
      @workload = workload
      @clock = clock
    end

    def measure(configuration, revision:)
      headless = Ruby::Gbc::Frontends::Headless.new(frames: @workload.frames, script: @workload.script)
      frontend = TimedFrontend.new(headless, clock: @clock)
      @workload.play(frontend, configuration)
      frame_seconds = frontend.frame_seconds.last(@workload.measured_frames)

      Measurement.new(workload: @workload.name, configuration:, revision:, frame_seconds:, digest: headless.digest)
    end
  end
end

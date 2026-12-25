# frozen_string_literal: true

require 'json'

module FrameBenchmark
  Measurement = Data.define(:workload, :configuration, :revision, :frame_seconds, :digest, :sound_digest)

  # What one process measured: the time of each frame after the warm-up, and the digests of the pictures and of the
  # sound of the whole run. It goes to the process that writes the table as a line of JSON.
  class Measurement
    # The sound needs all the frames in time, and not only the mean. One in a hundred may be late for reasons of the
    # computer.
    PERCENTAGE_IN_TIME = 99

    def self.from_json(line) = new(**JSON.parse(line, symbolize_names: true))

    def to_json(*) = to_h.to_json(*)

    def frames_per_second = frame_seconds.size / frame_seconds.sum

    # In seconds, what 99% of the frames take at most.
    def slow_frame = BenchmarkTools::Statistics.percentile(frame_seconds, PERCENTAGE_IN_TIME)
  end
end

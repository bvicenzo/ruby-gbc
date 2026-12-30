# frozen_string_literal: true

require 'json'

module FrameBenchmark
  Measurement = Data.define(
    :workload,
    :configuration,
    :revision,
    :frame_seconds,
    :jit_frame_seconds,
    :digest,
    :sound_digest
  )

  # What one process measured: the time of each frame after the warm-up, that of each frame since the JIT started, and the
  # digests of the pictures and of the sound of the whole run. It goes to the process that writes the table as a line of JSON.
  class Measurement
    # The sound needs all the frames in time, and not only the mean. One in a hundred may be late for reasons of the
    # computer.
    PERCENTAGE_IN_TIME = 99
    # In seconds: the two chunks of 804 samples, 48 000 a second, that wait for the sound card in a window. A frame that
    # takes longer leaves a gap in the sound (docs/benchmarks.md, "The pace of the sound card").
    SOUND_IN_STORE = 2 * 804 / 48_000.0

    def self.from_json(line) = new(**JSON.parse(line, symbolize_names: true))

    def to_json(*) = to_h.to_json(*)

    def frames_per_second = frame_seconds.size / frame_seconds.sum

    # In seconds, what 99% of the frames take at most.
    def slow_frame = BenchmarkTools::Statistics.percentile(frame_seconds, PERCENTAGE_IN_TIME)

    # In seconds, the worst that the JIT did to a frame while it compiled.
    def slowest_jit_frame = jit_frame_seconds.max

    # How many frames, since the JIT started, a window would have played with a gap in the sound.
    def frames_beyond_sound = jit_frame_seconds.count { |seconds| seconds > SOUND_IN_STORE }
  end
end

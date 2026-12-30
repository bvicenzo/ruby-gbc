# frozen_string_literal: true

require 'json'

module FrameBenchmark
  Measurement = Data.define(
    :workload,
    :configuration,
    :revision,
    :frame_seconds,
    :run_seconds,
    :digest,
    :sound_digest
  )

  # What one process measured: the time of each frame after the warm-up, that of each frame of the whole run, and the
  # digests of the pictures and of the sound of the run. It goes to the process that writes the table as a line of JSON.
  class Measurement
    # The sound needs all the frames in time, and not only the mean. One in a hundred may be late for reasons of the
    # computer.
    PERCENTAGE_IN_TIME = 99
    # In seconds. A frame makes one chunk of 804 samples, 48 000 a second, and at most two wait for the sound card in a
    # window (docs/benchmarks.md, "The pace of the sound card"). They are those of `Frontends::SoundPacing`, which is not
    # there when the emulator is that of an old commit.
    CHUNK_OF_SOUND = 804 / 48_000.0
    SOUND_IN_STORE = 2 * CHUNK_OF_SOUND

    def self.from_json(line) = new(**JSON.parse(line, symbolize_names: true))

    def to_json(*) = to_h.to_json(*)

    def frames_per_second = frame_seconds.size / frame_seconds.sum

    # In seconds, what 99% of the frames take at most.
    def slow_frame = BenchmarkTools::Statistics.percentile(frame_seconds, PERCENTAGE_IN_TIME)

    # In seconds. Its worst is usually the JIT, which stops the game while it compiles.
    def slowest_frame = run_seconds.max

    # How many times a window would have had no more sound to play, if to draw took no time. The sound starts with the
    # first frame. A frame that takes longer than what is in store leaves a gap, and the fast ones after it fill the
    # store again.
    def gaps_in_sound
      store = CHUNK_OF_SOUND

      run_seconds.drop(1).count do |seconds|
        gap = seconds > store
        store = [[store - seconds, 0].max + CHUNK_OF_SOUND, SOUND_IN_STORE].min

        gap
      end
    end
  end
end

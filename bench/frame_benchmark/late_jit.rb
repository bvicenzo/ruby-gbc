# frozen_string_literal: true

module FrameBenchmark
  # What the driver starts after some interpreted frames, and lets compile in each frame: the JIT of the configuration. A
  # driver of before plan 40 only starts it, always after 60 frames.
  LateJit = Data.define(:configuration) do
    def interpreted_frames = BenchmarkTools::Configuration.interpreted_frames(configuration)

    def start = BenchmarkTools::Configuration.start_jit(configuration)

    def allow_compiling = BenchmarkTools::Configuration.allow_compiling
  end
end

# frozen_string_literal: true

module FrameBenchmark
  # What the driver starts after its interpreted frames, and lets compile in each frame: the JIT of the configuration.
  LateJit = Data.define(:configuration) do
    def start = BenchmarkTools::Configuration.start_jit(configuration)

    def allow_compiling = BenchmarkTools::Configuration.allow_compiling
  end
end

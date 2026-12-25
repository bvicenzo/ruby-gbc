# frozen_string_literal: true

module FrameBenchmark
  # What the driver starts after its interpreted frames: the JIT of the configuration.
  LateJit = Data.define(:configuration) do
    def start = BenchmarkTools::Configuration.start_jit(configuration)
  end
end

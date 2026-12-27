# frozen_string_literal: true

module CpuBenchmark
  # The code measured does not emulate the console any more, so its speed says nothing.
  class BrokenVariant < BenchmarkTools::Error; end
end

# frozen_string_literal: true

# What the benchmarks of the CPU and of whole frames have in common. It loads nothing of the emulator, because a
# benchmark may measure the code of another commit (plans/19-frame-benchmark.md).
module BenchmarkTools
  REPOSITORY = File.expand_path('..', __dir__)

  # Base class of what goes wrong in a benchmark.
  class Error < StandardError; end

  # A process that was to measure did not.
  class FailedRun < Error; end

  # Seconds that only go forward, even if somebody sets the clock of the computer.
  CLOCK = -> { Process.clock_gettime(Process::CLOCK_MONOTONIC) }
end

require_relative 'benchmark_tools/statistics'
require_relative 'benchmark_tools/configuration'
require_relative 'benchmark_tools/last_line'
require_relative 'benchmark_tools/ruby_process'
require_relative 'benchmark_tools/machine'

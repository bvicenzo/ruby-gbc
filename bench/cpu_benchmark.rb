# frozen_string_literal: true

require_relative '../lib/ruby/gbc'
require_relative '../lib/ruby/gbc/frontends/jit'
require_relative '../spec/support/test_roms'

# Measures how fast the CPU runs without a JIT, with YJIT and with ZJIT, and compares it with variants of its own code
# (plans/09-cpu-benchmark.md). It is a tool of this repository, which the emulator never loads.
module CpuBenchmark
  # Base class of what goes wrong in a benchmark.
  class Error < StandardError; end

  # The code measured does not emulate the console any more, so its speed says nothing.
  class BrokenVariant < Error; end
end

require_relative 'cpu_benchmark/statistics'
require_relative 'cpu_benchmark/configuration'
require_relative 'cpu_benchmark/sample'
require_relative 'cpu_benchmark/workload'
require_relative 'cpu_benchmark/source_rewrite'
require_relative 'cpu_benchmark/variants'
require_relative 'cpu_benchmark/measurement'
require_relative 'cpu_benchmark/session'
require_relative 'cpu_benchmark/measuring_process'
require_relative 'cpu_benchmark/rounds'
require_relative 'cpu_benchmark/machine'
require_relative 'cpu_benchmark/report'

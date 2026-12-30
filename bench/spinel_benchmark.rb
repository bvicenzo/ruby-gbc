# frozen_string_literal: true

require_relative '../spec/support/test_roms/downloader'
require_relative 'benchmark_tools'

# Compiles the programs of `spinel/` with Spinel, the ahead-of-time compiler of Ruby's author, and runs them, so that
# the other benchmarks can measure them as one more configuration (docs/spinel.md). It is a tool of this repository,
# which the emulator never loads.
module SpinelBenchmark; end

require_relative 'spinel_benchmark/release'
require_relative 'spinel_benchmark/workaround'
require_relative 'spinel_benchmark/source_copy'
require_relative 'spinel_benchmark/compiler'
require_relative 'spinel_benchmark/compiled_process'
require_relative 'spinel_benchmark/either_process'

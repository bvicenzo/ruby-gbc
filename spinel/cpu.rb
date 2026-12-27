# frozen_string_literal: true

# What `bench/cpu.rb` does, for Spinel to compile: checks the CPU with Blargg's test ROMs, measures it, and prints the
# measurement as JSON. CRuby runs it too, so that a spec can check it:
#
#   ruby spinel/cpu.rb yjit baseline 5
#
# `rake bench:spinel` compiles and runs it. The code is always the one of the repository, and never a variant.
require_relative '../lib/ruby/gbc'
require_relative '../lib/ruby/gbc/frontends/jit'
require_relative '../bench/benchmark_tools'
require_relative '../spec/support/test_roms/directory'
require_relative '../spec/support/test_roms/rom_result'
require_relative '../spec/support/test_roms/serial_text'
require_relative '../bench/cpu_benchmark/broken_variant'
require_relative '../bench/cpu_benchmark/sample'
require_relative '../bench/cpu_benchmark/workload'
require_relative '../bench/cpu_benchmark/measurement'
require_relative '../bench/cpu_benchmark/session'

configuration, variant, runs = ARGV

begin
  puts CpuBenchmark::Session.blargg(runs: Integer(runs)).measure(configuration, variant).to_json
rescue BenchmarkTools::Error => error
  abort error.message
end

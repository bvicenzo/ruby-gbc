# frozen_string_literal: true

# Measures one variant of the CPU with one configuration, and prints the measurement as JSON:
#
#   ruby bench/cpu.rb yjit baseline 5
#
# `rake bench:cpu` and `rake bench:variants` run it for every configuration, and make a table.
require_relative 'cpu_benchmark'

configuration, variant, runs = ARGV

begin
  CpuBenchmark::Variants.load(variant)
  puts CpuBenchmark::Session.blargg(runs: Integer(runs)).measure(configuration, variant).to_json
rescue BenchmarkTools::Error => error
  abort error.message
end

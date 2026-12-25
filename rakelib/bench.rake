# frozen_string_literal: true

require_relative '../bench/cpu_benchmark'

namespace :bench do
  results_file = File.expand_path('../docs/benchmarks.md', __dir__)

  # Prints the table, and keeps it when RECORD has a title for it.
  measure = ->(variants:, rounds:, runs:) do
    configurations = ENV.fetch('CONFIGURATIONS', BenchmarkTools::Configuration::COMPARED.join(',')).split(',')
    process = CpuBenchmark::MeasuringProcess.new(runs:)
    conditions = "#{BenchmarkTools::Machine.current.description}; rounds: #{rounds}, runs in each: #{runs}"
    measurements = CpuBenchmark::Rounds.new(configurations:, variants:, count: rounds, process:).measurements
    title = ENV.fetch('RECORD', 'CPU')
    table = CpuBenchmark::Report.new(measurements, title:, conditions:).to_markdown

    puts table
    File.write(results_file, "\n#{table}", mode: 'a') if ENV.has_key?('RECORD')
  rescue BenchmarkTools::Error => error
    abort error.message
  end

  desc "Measure the CPU with no JIT, YJIT and ZJIT; RECORD='<title>' keeps the table in docs/benchmarks.md"
  task(:cpu) { measure.call(variants: [CpuBenchmark::Variants::BASELINE], rounds: 1, runs: 5) }

  desc "Compare variants of the CPU's code: VARIANTS=a,b ROUNDS=3 CONFIGURATIONS=yjit, or all of them"
  task :variants do
    asked = ENV.fetch('VARIANTS', CpuBenchmark::Variants.names.join(',')).split(',')
    variants = [CpuBenchmark::Variants::BASELINE, *asked].uniq

    measure.call(variants:, rounds: Integer(ENV.fetch('ROUNDS', '3')), runs: 3)
  end
end

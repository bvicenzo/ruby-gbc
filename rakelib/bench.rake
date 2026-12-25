# frozen_string_literal: true

require_relative 'benchmark_results'

namespace :bench do
  measure_cpu = ->(variants:, rounds:, runs:) do
    BenchmarkResults.record('CPU', note: "rounds: #{rounds}, runs in each: #{runs}") do |labels|
      process = CpuBenchmark::MeasuringProcess.new(runs:)
      configurations = BenchmarkResults.configurations(BenchmarkTools::Configuration::COMPARED)
      measurements = CpuBenchmark::Rounds.new(configurations:, variants:, count: rounds, process:).measurements

      CpuBenchmark::Report.new(measurements, **labels)
    end
  end

  desc "Measure the CPU with no JIT, YJIT and ZJIT; RECORD='<title>' keeps the table in docs/benchmarks.md"
  task(:cpu) { measure_cpu.call(variants: [CpuBenchmark::Variants::BASELINE], rounds: 1, runs: 5) }

  desc "Compare variants of the CPU's code: VARIANTS=a,b ROUNDS=3 CONFIGURATIONS=yjit, or all of them"
  task :variants do
    asked = ENV.fetch('VARIANTS', CpuBenchmark::Variants.names.join(',')).split(',')
    variants = [CpuBenchmark::Variants::BASELINE, *asked].uniq

    measure_cpu.call(variants:, rounds: Integer(ENV.fetch('ROUNDS', '3')), runs: 3)
  end

  desc 'Measure whole frames of games: WORKLOADS=a,b CONFIGURATIONS=yjit, or all of them; ROUNDS=1'
  task :frames do
    count = Integer(ENV.fetch('ROUNDS', '1'))

    BenchmarkResults.record('Frames', note: "rounds: #{count}") do |labels|
      configurations = BenchmarkResults.configurations(BenchmarkTools::Configuration::COMPARED)
      revisions = [FrameBenchmark::Revision.current]
      workloads = BenchmarkResults.workloads
      rounds = FrameBenchmark::Rounds.new(workloads:, configurations:, revisions:, count:)

      FrameBenchmark::Report.new(rounds.measurements, **labels)
    end
  end

  desc 'Compare the frames of the code as it is with those of a commit, in turns: WORKLOADS=a,b ROUNDS=5'
  task :compare, [:commit] do |_task, arguments|
    commit = arguments.fetch(:commit, 'HEAD')
    count = Integer(ENV.fetch('ROUNDS', '5'))

    BenchmarkResults.record("Frames, compared with #{commit}", note: "rounds: #{count}") do |labels|
      configurations = BenchmarkResults.configurations(%w[yjit])
      workloads = BenchmarkResults.workloads

      FrameBenchmark::Revision.checked_out(commit) do |before|
        revisions = [before, FrameBenchmark::Revision.current]
        rounds = FrameBenchmark::Rounds.new(workloads:, configurations:, revisions:, count:)

        FrameBenchmark::ComparisonReport.new(rounds.measurements, **labels)
      end
    end
  end
end

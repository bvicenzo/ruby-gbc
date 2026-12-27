# frozen_string_literal: true

require_relative '../bench/spinel_benchmark'
require_relative 'benchmark_results'

namespace :bench do
  ruby = BenchmarkTools::Configuration::COMPARED
  baseline = [CpuBenchmark::Variants::BASELINE]

  # `other_process` may have the `process:` that runs the measurements, when it is not Ruby.
  measure_cpu = ->(title, rounds:, runs:, variants: baseline, compared: ruby, subject: nil, **other_process) do
    BenchmarkResults.record(title, note: "rounds: #{rounds}, runs in each: #{runs}", subject:) do |labels|
      process = CpuBenchmark::MeasuringProcess.new(runs:, **other_process)
      configurations = BenchmarkResults.configurations(compared)
      measurements = CpuBenchmark::Rounds.new(configurations:, variants:, count: rounds, process:).measurements

      CpuBenchmark::Report.new(measurements, **labels)
    end
  end

  measure_frames = ->(title, count:, compared: ruby, subject: nil, process: FrameBenchmark::MeasuringProcess.new) do
    BenchmarkResults.record(title, note: "rounds: #{count}", subject:) do |labels|
      configurations = BenchmarkResults.configurations(compared)
      revisions = [FrameBenchmark::Revision.current]
      workloads = BenchmarkResults.workloads
      rounds = FrameBenchmark::Rounds.new(workloads:, configurations:, revisions:, count:, process:)

      FrameBenchmark::Report.new(rounds.measurements, **labels)
    end
  end

  # Runs a script of `bench/` with Ruby, or the program with the same name in `spinel/`, compiled.
  ruby_or_spinel = ->(script) do
    program = File.join(BenchmarkTools::REPOSITORY, 'spinel', File.basename(script))

    SpinelBenchmark::EitherProcess
      .new(ruby: BenchmarkTools::RubyProcess.new(script), compiled: SpinelBenchmark::CompiledProcess.new(program))
  end

  desc "Measure the CPU with no JIT, YJIT and ZJIT; RECORD='<title>' keeps the table in docs/benchmarks.md"
  task(:cpu) { measure_cpu.call('CPU', rounds: 1, runs: 5) }

  desc "Compare variants of the CPU's code: VARIANTS=a,b ROUNDS=3 CONFIGURATIONS=yjit, or all of them"
  task :variants do
    asked = ENV.fetch('VARIANTS', CpuBenchmark::Variants.names.join(',')).split(',')

    measure_cpu.call('CPU', variants: [*baseline, *asked].uniq, rounds: Integer(ENV.fetch('ROUNDS', '3')), runs: 3)
  end

  desc 'Measure whole frames of games: WORKLOADS=a,b CONFIGURATIONS=yjit, or all of them; ROUNDS=1'
  task(:frames) { measure_frames.call('Frames', count: Integer(ENV.fetch('ROUNDS', '1'))) }

  desc 'Measure the CPU and the games compiled by Spinel, beside Ruby: WORKLOADS=a,b CONFIGURATIONS=spinel ROUNDS=1'
  task :spinel do
    count = Integer(ENV.fetch('ROUNDS', '1'))
    compared = [*ruby, *SpinelBenchmark::Compiler::COMPARED]
    cpu_process = ruby_or_spinel.call(CpuBenchmark::MeasuringProcess::SCRIPT)
    frames_process = FrameBenchmark::MeasuringProcess.new(ruby_or_spinel.call(FrameBenchmark::MeasuringProcess::SCRIPT))

    measure_cpu.call('Spinel', subject: 'CPU', rounds: count, runs: 3, compared:, process: cpu_process)
    measure_frames.call('Spinel', subject: 'frames', count:, compared:, process: frames_process)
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

# frozen_string_literal: true

require_relative '../bench/spinel_benchmark'
require_relative 'benchmark_results'

namespace :bench do
  ruby_configurations = BenchmarkTools::Configuration::COMPARED
  baseline = [CpuBenchmark::Variants::BASELINE]

  measure_cpu = ->(title, process:, note:, count: 1, variants: baseline, compared: ruby_configurations, subject: nil) do
    BenchmarkResults.record(title, note: "rounds: #{count}, #{note}", subject:) do |labels|
      configurations = BenchmarkResults.configurations(compared)
      measurements = CpuBenchmark::Rounds.new(configurations:, variants:, count:, process:).measurements

      CpuBenchmark::Report.new(measurements, **labels)
    end
  end

  measure_frames = ->(title, process:, count:, compared: ruby_configurations, subject: nil) do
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
  task(:cpu) { measure_cpu.call('CPU', process: CpuBenchmark::MeasuringProcess.new(runs: 5), note: 'runs in each: 5') }

  desc "Compare variants of the CPU's code: VARIANTS=a,b ROUNDS=3 CONFIGURATIONS=yjit, or all of them"
  task :variants do
    asked = ENV.fetch('VARIANTS', CpuBenchmark::Variants.names.join(',')).split(',')
    process = CpuBenchmark::MeasuringProcess.new(runs: 3)
    count = Integer(ENV.fetch('ROUNDS', '3'))

    measure_cpu.call('CPU', process:, note: 'runs in each: 3', count:, variants: [*baseline, *asked].uniq)
  end

  desc 'Measure whole frames of games: WORKLOADS=a,b CONFIGURATIONS=yjit, or all of them; ROUNDS=1'
  task :frames do
    count = Integer(ENV.fetch('ROUNDS', '1'))

    measure_frames.call('Frames', process: FrameBenchmark::MeasuringProcess.new, count:)
  end

  desc 'Measure the CPU and the games compiled by Spinel: WORKLOADS=a,b CONFIGURATIONS=yjit,spinel ROUNDS=1'
  task :spinel do
    count = Integer(ENV.fetch('ROUNDS', '1'))
    compared = [*ruby_configurations, *SpinelBenchmark::Compiler::COMPARED]
    scripts = [CpuBenchmark::MeasuringProcess::SCRIPT, FrameBenchmark::MeasuringProcess::SCRIPT]
    cpu_programs, frames_programs = scripts.map { |script| ruby_or_spinel.call(script) }
    [cpu_programs, frames_programs].each { |programs| programs.prepare(BenchmarkResults.configurations(compared)) }

    cpu_process = CpuBenchmark::MeasuringProcess.new(runs: 3, process: cpu_programs)
    measure_cpu.call('Spinel', subject: 'CPU', process: cpu_process, note: 'runs in each: 3', count:, compared:)
    frames_process = FrameBenchmark::MeasuringProcess.new(frames_programs)
    measure_frames.call('Spinel', subject: 'frames', process: frames_process, count:, compared:)
  rescue BenchmarkTools::Error => error
    abort error.message
  end

  desc 'Compare the frames of the code with those of a commit, in turns: WORKLOADS=a,b CONFIGURATIONS=zjit ROUNDS=5'
  task :compare, [:commit] do |_task, arguments|
    commit = arguments.fetch(:commit, 'HEAD')
    count = Integer(ENV.fetch('ROUNDS', '5'))

    BenchmarkResults.record("Frames, compared with #{commit}", note: "rounds: #{count}") do |labels|
      configurations = BenchmarkResults.configurations([BenchmarkTools::Configuration::TARGET])
      workloads = BenchmarkResults.workloads

      FrameBenchmark::Revision.checked_out(commit) do |before|
        revisions = [before, FrameBenchmark::Revision.current]
        rounds = FrameBenchmark::Rounds.new(workloads:, configurations:, revisions:, count:)

        FrameBenchmark::ComparisonReport.new(rounds.measurements, **labels)
      end
    end
  end
end

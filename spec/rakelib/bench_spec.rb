# frozen_string_literal: true

require 'rake'

require_relative '../../bench/cpu_benchmark'
require_relative '../../bench/frame_benchmark'
require_relative '../../bench/spinel_benchmark'

RSpec.describe 'rake bench', type: :task do
  describe '#invoke' do
    around do |example|
      Rake.with_application do
        load File.expand_path('../../rakelib/bench.rake', __dir__)
        example.run
      end
    rescue SystemExit
      # RSpec lets this one through, and the run would end here without a failure to show.
      raise 'The task stopped, and the example did not expect it'
    end

    context 'when the task is bench:cpu' do
      subject(:task) { Rake::Task['bench:cpu'] }

      let(:process) { instance_double(CpuBenchmark::MeasuringProcess) }

      before { allow(CpuBenchmark::MeasuringProcess).to receive(:new).with(runs: 5).and_return(process) }

      context 'but a process fails' do
        before do
          stub_const('ENV', {})
          allow(process).to receive(:measure).and_raise(BenchmarkTools::FailedRun, 'the benchmark failed')
        end

        it 'fails with its words' do
          expect { task.invoke }.to fail_the_task.and output("the benchmark failed\n").to_stderr
        end
      end

      context 'and every process measures' do
        before do
          allow(process).to receive(:measure) do |configuration, variant|
            CpuBenchmark::Measurement.new(configuration:, variant:, machine_cycles: 1, speeds: [1.048576])
          end
          allow(File).to receive(:write)
        end

        context 'and there is no title to record with' do
          before { stub_const('ENV', {}) }

          it 'prints a line for each of the three configurations, and changes no file', :aggregate_failures do
            expect { task.invoke }
              .to output(/interpreter \| baseline \| 1.05 \| 100%.*^\| yjit \|.*^\| zjit \|/m).to_stdout
            expect(File).not_to have_received(:write)
          end
        end

        context 'and there is a title to record with' do
          before { stub_const('ENV', { 'RECORD' => 'After a change', 'CONFIGURATIONS' => 'yjit' }) }

          it 'adds the table to the results', :aggregate_failures do
            expect { task.invoke }.to output(/### After a change/).to_stdout
            expect(File)
              .to have_received(:write).with(%r{/docs/benchmarks\.md\z}, /\A\n### After a change\n/, mode: 'a')
          end
        end
      end
    end

    context 'when the task is bench:variants' do
      subject(:task) { Rake::Task['bench:variants'] }

      let(:process) { instance_double(CpuBenchmark::MeasuringProcess) }

      before do
        allow(CpuBenchmark::MeasuringProcess).to receive(:new).with(runs: 3).and_return(process)
        allow(process).to receive(:measure) do |configuration, variant|
          CpuBenchmark::Measurement.new(configuration:, variant:, machine_cycles: 1, speeds: [1.0])
        end
      end

      context 'and no variant is named' do
        before { stub_const('ENV', { 'CONFIGURATIONS' => 'yjit', 'ROUNDS' => '1' }) }

        it 'measures all of them' do
          expect { task.invoke }
            .to output(/yjit \| baseline \|.*yjit \| bits_helpers \|.*yjit \| register_pairs \|/m).to_stdout
        end
      end

      context 'and some variants are named' do
        before { stub_const('ENV', { 'CONFIGURATIONS' => 'yjit', 'VARIANTS' => 'bits_helpers' }) }

        it 'measures them beside the baseline, in three rounds', :aggregate_failures do
          expect { task.invoke }.to output(/bits_helpers .*\| \+0.0% \| \+0.0%, \+0.0%, \+0.0% \|$/).to_stdout
          expect(process).to have_received(:measure).exactly(6).times
        end
      end
    end

    context 'when the task is bench:frames' do
      subject(:task) { Rake::Task['bench:frames'] }

      let(:process) { instance_double(FrameBenchmark::MeasuringProcess) }

      before do
        allow(File).to receive(:file?).and_return(true)
        allow(FrameBenchmark::MeasuringProcess).to receive(:new).and_return(process)
        allow(process).to receive(:measure) do |workload, configuration, revision|
          FrameBenchmark::Measurement.new(
            workload: workload.name,
            configuration:,
            revision: revision.name,
            frame_seconds: [0.01],
            run_seconds: [0.02],
            digest: 'ab',
            sound_digest: 'ef'
          )
        end
      end

      context 'and nothing is chosen' do
        before { stub_const('ENV', {}) }

        it 'measures every workload with the three configurations, once', :aggregate_failures do
          expect { task.invoke }.to output(/rounds: 1$.*fairylake \| interpreter \| 100.0 .*96 \| zjit \|/m).to_stdout
          expect(process).to have_received(:measure).exactly(18).times
        end
      end

      context 'and the workloads, the configurations and the rounds are chosen' do
        before { stub_const('ENV', { 'WORKLOADS' => 'pokemon-red', 'CONFIGURATIONS' => 'yjit', 'ROUNDS' => '2' }) }

        it 'measures only those', :aggregate_failures do
          expect { task.invoke }.to output(/^\|---.*\n\| pokemon-red \| yjit \|.*\n\z/).to_stdout
          expect(process).to have_received(:measure).twice
        end
      end
    end

    context 'when the task is bench:spinel' do
      subject(:task) { Rake::Task['bench:spinel'] }

      let(:cpu_process) { instance_double(CpuBenchmark::MeasuringProcess) }
      let(:frames_process) { instance_double(FrameBenchmark::MeasuringProcess) }

      let(:compiler) { instance_double(SpinelBenchmark::Compiler, executable: 'an executable') }

      before do
        allow(File).to receive(:file?).and_return(true)
        allow(SpinelBenchmark::Compiler).to receive(:new).and_return(compiler)
        allow(CpuBenchmark::MeasuringProcess)
          .to receive(:new).with(runs: 3, process: an_instance_of(SpinelBenchmark::EitherProcess)).and_return(cpu_process)
        allow(FrameBenchmark::MeasuringProcess)
          .to receive(:new).with(an_instance_of(SpinelBenchmark::EitherProcess)).and_return(frames_process)
        allow(cpu_process).to receive(:measure) do |configuration, variant|
          CpuBenchmark::Measurement.new(configuration:, variant:, machine_cycles: 1, speeds: [1.048576])
        end
        allow(frames_process).to receive(:measure) do |workload, configuration, revision|
          FrameBenchmark::Measurement.new(
            workload: workload.name,
            configuration:,
            revision: revision.name,
            frame_seconds: [0.01],
            run_seconds: [0.02],
            digest: 'ab',
            sound_digest: 'ef'
          )
        end
      end

      context 'but a program does not compile' do
        before do
          stub_const('ENV', {})
          allow(compiler).to receive(:executable).and_raise(BenchmarkTools::FailedRun, 'Spinel did not compile')
        end

        it 'fails with its words, and measures nothing', :aggregate_failures do
          expect { task.invoke }.to fail_the_task.and output("Spinel did not compile\n").to_stderr
          expect(cpu_process).not_to have_received(:measure)
        end
      end

      context 'and nothing is chosen' do
        before { stub_const('ENV', {}) }

        it 'measures the CPU and every workload with the three of Ruby and the three of Spinel', :aggregate_failures do
          tables = /### Spinel: CPU$.*^\| spinel with types \| baseline .*### Spinel: frames$.*96 \| spinel \|/m

          expect { task.invoke }.to output(tables).to_stdout
          expect(cpu_process).to have_received(:measure).exactly(6).times
          expect(frames_process).to have_received(:measure).exactly(36).times
        end

        it 'compiles both programs before it measures anything', :aggregate_failures do
          expect { task.invoke }.to output.to_stdout
          expect(compiler).to have_received(:executable).exactly(6).times.ordered
          expect(cpu_process).to have_received(:measure).exactly(6).times.ordered
        end
      end

      context 'and the workloads, the configurations and the rounds are chosen' do
        before { stub_const('ENV', { 'WORKLOADS' => 'fairylake', 'CONFIGURATIONS' => 'spinel', 'ROUNDS' => '2' }) }

        it 'measures only those', :aggregate_failures do
          expect { task.invoke }.to output(/rounds: 2.*^\| fairylake \| spinel \|.*\n\z/m).to_stdout
          expect(cpu_process).to have_received(:measure).twice
          expect(frames_process).to have_received(:measure).twice
        end
      end
    end

    context 'when the task is bench:compare' do
      subject(:task) { Rake::Task['bench:compare'] }

      let(:process) { instance_double(FrameBenchmark::MeasuringProcess) }
      let(:before_revision) { FrameBenchmark::Revision.new(name: 'before', root: '/elsewhere') }

      before do
        stub_const('ENV', { 'WORKLOADS' => 'fairylake' })
        allow(File).to receive(:file?).and_return(true)
        allow(FrameBenchmark::MeasuringProcess).to receive(:new).and_return(process)
        allow(process).to receive(:measure) do |workload, configuration, revision|
          FrameBenchmark::Measurement.new(
            workload: workload.name,
            configuration:,
            revision: revision.name,
            frame_seconds: [{ 'before' => 0.02, 'now' => 0.01 }.fetch(revision.name)],
            run_seconds: [0.02],
            digest: 'ab',
            sound_digest: 'ef'
          )
        end
      end

      context 'and no commit is given' do
        before { allow(FrameBenchmark::Revision).to receive(:checked_out).with('HEAD').and_yield(before_revision) }

        it 'compares with the last one, in five rounds with the JIT that a game plays with', :aggregate_failures do
          expect { task.invoke }
            .to output(/### Frames, compared with HEAD$.*fairylake \| zjit \| 50.0 → 100.0 .*\| \+100.0% \|/m).to_stdout
          expect(process).to have_received(:measure).exactly(10).times
        end
      end

      context 'and a commit is given' do
        before { allow(FrameBenchmark::Revision).to receive(:checked_out).with('abc123').and_yield(before_revision) }

        it 'compares with it' do
          expect { task.invoke('abc123') }.to output(/### Frames, compared with abc123$/).to_stdout
        end
      end
    end
  end
end

# frozen_string_literal: true

require 'rake'

require_relative '../../bench/cpu_benchmark'

RSpec.describe 'rake bench', type: :task do
  describe 'cpu' do
    subject(:task) { Rake::Task['bench:cpu'] }

    let(:process) { instance_double(CpuBenchmark::MeasuringProcess) }

    around do |example|
      Rake.with_application do
        load File.expand_path('../../rakelib/bench.rake', __dir__)
        example.run
      end
    rescue SystemExit
      # RSpec lets this one through, and the run would end here without a failure to show.
      raise 'The task stopped, and the example did not expect it'
    end

    before { allow(CpuBenchmark::MeasuringProcess).to receive(:new).with(runs: 5).and_return(process) }

    context 'when a process fails' do
      before do
        stub_const('ENV', {})
        allow(process).to receive(:measure).and_raise(CpuBenchmark::FailedRun, 'the benchmark failed')
      end

      it 'fails with its words' do
        expect { task.invoke }.to fail_the_task.and output("the benchmark failed\n").to_stderr
      end
    end

    context 'when every process measures' do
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

  describe 'variants' do
    subject(:task) { Rake::Task['bench:variants'] }

    let(:process) { instance_double(CpuBenchmark::MeasuringProcess) }

    around do |example|
      Rake.with_application do
        load File.expand_path('../../rakelib/bench.rake', __dir__)
        example.run
      end
    rescue SystemExit
      # RSpec lets this one through, and the run would end here without a failure to show.
      raise 'The task stopped, and the example did not expect it'
    end

    before do
      allow(CpuBenchmark::MeasuringProcess).to receive(:new).with(runs: 3).and_return(process)
      allow(process).to receive(:measure) do |configuration, variant|
        CpuBenchmark::Measurement.new(configuration:, variant:, machine_cycles: 1, speeds: [1.0])
      end
    end

    context 'when no variant is named' do
      before { stub_const('ENV', { 'CONFIGURATIONS' => 'yjit', 'ROUNDS' => '1' }) }

      it 'measures all of them' do
        expect { task.invoke }
          .to output(/yjit \| baseline \|.*yjit \| bits_helpers \|.*yjit \| register_pairs \|/m).to_stdout
      end
    end

    context 'when some variants are named' do
      before { stub_const('ENV', { 'CONFIGURATIONS' => 'yjit', 'VARIANTS' => 'bits_helpers' }) }

      it 'measures them beside the baseline, in three rounds', :aggregate_failures do
        expect { task.invoke }.to output(/bits_helpers .*\| \+0.0% \| \+0.0%, \+0.0%, \+0.0% \|$/).to_stdout
        expect(process).to have_received(:measure).exactly(6).times
      end
    end
  end
end

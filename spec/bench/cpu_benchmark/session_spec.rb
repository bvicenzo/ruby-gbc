# frozen_string_literal: true

require_relative '../../../bench/cpu_benchmark'

RSpec.describe CpuBenchmark::Session do
  describe '#measure' do
    subject(:session) { described_class.new(check:, workload:, runs: 2) }

    let(:check) { instance_double(CpuBenchmark::Workload) }
    let(:workload) { instance_double(CpuBenchmark::Workload) }

    before { allow(BenchmarkTools::Configuration).to receive(:start_jit) }

    context 'when the check finds that the CPU is wrong' do
      before do
        allow(workload).to receive(:run)
        allow(check).to receive(:run).and_raise(CpuBenchmark::BrokenVariant)
      end

      it 'measures nothing' do
        expect { session.measure('yjit', 'baseline') }.to raise_error(CpuBenchmark::BrokenVariant)
      end
    end

    context 'when the check passes' do
      let(:interpreted_run) { CpuBenchmark::Sample.new(machine_cycles: 8_000_000, seconds: 8.0) }
      let(:first_run) { CpuBenchmark::Sample.new(machine_cycles: 8_000_000, seconds: 2.0) }
      let(:second_run) { CpuBenchmark::Sample.new(machine_cycles: 8_000_000, seconds: 1.0) }

      before do
        allow(check).to receive(:run)
        allow(workload).to receive(:run).and_return(interpreted_run, first_run, second_run)
      end

      it 'runs interpreted before the JIT starts, and then checks before it measures' do
        steps = []
        allow(workload).to receive(:run) { steps.push(:run) && first_run }
        allow(BenchmarkTools::Configuration).to receive(:start_jit) { |configuration| steps << configuration }
        allow(check).to receive(:run) { steps << :check }
        session.measure('yjit', 'baseline')

        expect(steps).to eq([:run, 'yjit', :check, :run, :run])
      end

      it 'gives the speed of each run that came after' do
        expect(session.measure('yjit', 'bits_helpers')).to have_attributes(
          configuration: 'yjit',
          variant: 'bits_helpers',
          machine_cycles: 8_000_000,
          speeds: [4.0, 8.0]
        )
      end
    end
  end
end

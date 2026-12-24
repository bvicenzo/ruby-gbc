# frozen_string_literal: true

require_relative '../../../bench/cpu_benchmark'

RSpec.describe CpuBenchmark::Rounds do
  describe '#measurements' do
    subject(:rounds) do
      described_class.new(configurations: %w[yjit zjit], variants: %w[baseline faster], count: 2, process:)
    end

    let(:process) { instance_double(CpuBenchmark::MeasuringProcess) }

    context 'when a variant took another number of machine cycles' do
      before do
        baseline = CpuBenchmark::Measurement
          .new(configuration: 'yjit', variant: 'baseline', machine_cycles: 10, speeds: [1.0])
        allow(process).to receive(:measure).and_return(baseline, baseline.with(variant: 'faster', machine_cycles: 11))
      end

      it 'raises BrokenVariant' do
        expect { rounds.measurements }
          .to raise_error(CpuBenchmark::BrokenVariant, 'faster took 11 machine cycles, and baseline 10')
      end
    end

    context 'when all of them took the same' do
      before do
        allow(process).to receive(:measure) do |configuration, variant|
          CpuBenchmark::Measurement.new(configuration:, variant:, machine_cycles: 10, speeds: [1.0])
        end
      end

      it 'gives one list for each round, and every second one visits the variants the other way' do
        visited = rounds.measurements.map { |round| round.map { |one| "#{one.configuration} #{one.variant}" } }

        expect(visited).to eq(
          [
            ['yjit baseline', 'yjit faster', 'zjit baseline', 'zjit faster'],
            ['yjit faster', 'yjit baseline', 'zjit faster', 'zjit baseline']
          ]
        )
      end
    end
  end
end

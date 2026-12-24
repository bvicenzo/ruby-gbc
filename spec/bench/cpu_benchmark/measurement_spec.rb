# frozen_string_literal: true

require_relative '../../../bench/cpu_benchmark'

RSpec.describe CpuBenchmark::Measurement do
  describe '#speed' do
    subject(:measurement) do
      described_class.new(configuration: 'yjit', variant: 'baseline', machine_cycles: 7, speeds: [3.0, 1.0, 2.0])
    end

    it('is the median of the runs') { expect(measurement.speed).to eq(2.0) }
  end

  describe '.from_json' do
    subject(:measurement) do
      described_class.new(configuration: 'yjit', variant: 'baseline', machine_cycles: 7, speeds: [3.0, 1.0, 2.0])
    end

    it('gives back what to_json wrote') { expect(described_class.from_json(measurement.to_json)).to eq(measurement) }
  end
end

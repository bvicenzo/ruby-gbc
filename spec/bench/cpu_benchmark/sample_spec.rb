# frozen_string_literal: true

require_relative '../../../bench/cpu_benchmark'

RSpec.describe CpuBenchmark::Sample do
  describe '#speed' do
    subject(:sample) { described_class.new(machine_cycles: 6_000_000, seconds: 2.0) }

    it('is in millions of machine cycles a second') { expect(sample.speed).to eq(3.0) }
  end

  describe '#+' do
    subject(:sample) { described_class.new(machine_cycles: 6, seconds: 2.0) }

    let(:other_sample) { described_class.new(machine_cycles: 4, seconds: 0.5) }

    it 'adds the work and the time' do
      expect(sample + other_sample).to have_attributes(machine_cycles: 10, seconds: 2.5)
    end
  end
end

# frozen_string_literal: true

require_relative '../../../bench/benchmark_tools'

RSpec.describe BenchmarkTools::Statistics do
  describe '.median' do
    context 'when the count of values is odd' do
      it('is the one in the middle') { expect(described_class.median([9, 1, 4])).to eq(4) }
    end

    context 'when the count of values is even' do
      it('is halfway between the two in the middle') { expect(described_class.median([1, 9, 4, 5])).to eq(4.5) }
    end
  end

  describe '.percentile' do
    context 'when the share falls on one of the values' do
      it('is that value') { expect(described_class.percentile((1..200).to_a.reverse, 99)).to eq(198) }
    end

    context 'when the share falls between two values' do
      it('is the one after') { expect(described_class.percentile([30, 10, 20], 50)).to eq(20) }
    end
  end

  describe '.spread' do
    context 'when the farthest value is above the median' do
      it('is its distance, as a percentage') { expect(described_class.spread([9.0, 10.0, 12.0])).to eq(20.0) }
    end

    context 'when the farthest value is below the median' do
      it('is its distance, as a percentage') { expect(described_class.spread([7.0, 10.0, 11.0])).to eq(30.0) }
    end

    context 'when there is one value' do
      it { expect(described_class.spread([10.0])).to eq(0.0) }
    end
  end
end

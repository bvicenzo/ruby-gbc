# frozen_string_literal: true

require_relative '../../../bench/cpu_benchmark'

RSpec.describe CpuBenchmark::Variants do
  describe '.names' do
    it 'has the baseline first, and then each file of the folder', :aggregate_failures do
      expect(described_class.names.first).to eq('baseline')
      expect(described_class.names).to include('bits_helpers')
    end
  end

  describe '.path' do
    context 'when there is no variant with the name' do
      it 'raises UnknownVariant, with the names that there are' do
        expect { described_class.path('faster') }
          .to raise_error(CpuBenchmark::UnknownVariant, /no variant "faster"; there are baseline, .*bits_helpers/)
      end
    end

    context 'when there is one' do
      it { expect(File).to exist(described_class.path('bits_helpers')) }
    end
  end

  describe '.load' do
    before { allow(described_class).to receive(:require) }

    context 'when it is the baseline' do
      it 'changes nothing' do
        described_class.load('baseline')

        expect(described_class).not_to have_received(:require)
      end
    end

    context 'when it is a variant' do
      it 'loads its file' do
        described_class.load('bits_helpers')

        expect(described_class).to have_received(:require).with(described_class.path('bits_helpers'))
      end
    end
  end
end

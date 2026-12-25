# frozen_string_literal: true

# https://gbdev.io/pandocs/Audio_details.html#obscure-behavior: in each dot the filter keeps 0.999958 of the distance to
# a level that stays still, so in the 87.38 dots of a sample it keeps 0.99634.
RSpec.describe Ruby::Gbc::Apu::HighPassFilter do
  describe '#apply' do
    subject(:filter) { described_class.new(rate: 48_000) }

    context 'when a side goes up and stays there' do
      it 'takes it back to the middle little by little', :aggregate_failures do
        expect(filter.apply([10_000, 0] * 3)).to eq([10_000, 0, 9963, 0, 9927, 0])
        expect(filter.apply([10_000, 0] * 4000).last(2)).to eq([0, 0])
      end
    end

    context 'when a side goes to the middle after a long time up' do
      before { filter.apply([0, 10_000] * 5000) }

      it('goes down by as much') { expect(filter.apply([0, 0])).to eq([0, -10_000]) }
    end
  end

  describe '#charge' do
    subject(:filter) { described_class.new(rate: 48_000) }

    before { filter.charge(500, -200) }

    it('makes those levels the middle') { expect(filter.apply([500, -200, 600, -200])).to eq([0, 0, 100, 0]) }
  end
end

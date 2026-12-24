# frozen_string_literal: true

# The digits are those of Gambatte's ROMs:
# https://github.com/pokemon-speedrunning/gambatte-core/blob/master/test/testrunner.cpp
RSpec.describe TestRoms::ScreenText do
  describe '#to_s' do
    context 'when the screen has digits at its top left corner' do
      subject(:text) { described_class.new(ScreenOfDigits.with('90AF')) }

      it('is the digits') { expect(text.to_s).to eq('90AF') }
    end

    context 'when it has nothing there' do
      subject(:text) { described_class.new(Array.new(160 * 144, 0x7FFF)) }

      it('is empty') { expect(text.to_s).to eq('') }
    end

    context 'when it has something that is no digit' do
      subject(:text) { described_class.new(Array.new(160 * 144, 0)) }

      it('is empty') { expect(text.to_s).to eq('') }
    end
  end
end

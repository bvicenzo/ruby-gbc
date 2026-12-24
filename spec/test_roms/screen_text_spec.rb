# frozen_string_literal: true

# The digits are those of Gambatte's ROMs:
# https://github.com/pokemon-speedrunning/gambatte-core/blob/master/test/testrunner.cpp
RSpec.describe TestRoms::ScreenText do
  # Each ROM of Gambatte has the 16 digits at $7A00, with both bytes of each row alike.
  describe 'DIGITS' do
    context(
      'when a ROM of the suite is there',
      test_rom: 'gambatte/oamdma/oamdmasrc80_halt_m2irq_read8000_dmg08_cgb04c_out81.gbc'
    ) do
      let(:digits) { File.binread(test_rom_path(rom), 256, 0x7A00) }
      let(:rom) { 'gambatte/oamdma/oamdmasrc80_halt_m2irq_read8000_dmg08_cgb04c_out81.gbc' }

      it 'has the digits that the ROM draws' do
        rows = digits.bytes.each_slice(16).map { |tile| tile.each_slice(2).map(&:first) }

        expect(described_class::DIGITS.keys).to eq(rows)
      end
    end
  end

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

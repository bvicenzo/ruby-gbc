# frozen_string_literal: true

RSpec.describe Ruby::Gbc::Cartridge do
  describe '#inspect' do
    subject(:cartridge) { described_class.new(header:, rom: Array.new(32_768, 0)) }

    let(:header) { Ruby::Gbc::Cartridge::Header.parse(RomImage.build(title: 'TETRIS')) }

    it 'tells the title and the size, and not every byte of the ROM' do
      expect(cartridge.inspect).to eq('#<Ruby::Gbc::Cartridge "TETRIS", 32768 bytes>')
    end
  end
end

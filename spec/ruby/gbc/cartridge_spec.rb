# frozen_string_literal: true

require 'pp'

# None of these may show every byte of the ROM: a console session prints with `pp`, and a message with `to_s`.
RSpec.describe Ruby::Gbc::Cartridge do
  describe '#inspect' do
    subject(:cartridge) { described_class.new(header:, rom: Array.new(32_768, 0)) }

    let(:header) { Ruby::Gbc::Cartridge::Header.parse(RomImage.build(title: 'TETRIS')) }

    it { expect(cartridge.inspect).to eq('#<Ruby::Gbc::Cartridge "TETRIS", 32768 bytes>') }
  end

  describe '#to_s' do
    subject(:cartridge) { described_class.new(header:, rom: Array.new(32_768, 0)) }

    let(:header) { Ruby::Gbc::Cartridge::Header.parse(RomImage.build(title: 'TETRIS')) }

    it { expect(cartridge.to_s).to eq('#<Ruby::Gbc::Cartridge "TETRIS", 32768 bytes>') }
  end

  describe '#pretty_print' do
    subject(:cartridge) { described_class.new(header:, rom: Array.new(32_768, 0)) }

    let(:header) { Ruby::Gbc::Cartridge::Header.parse(RomImage.build(title: 'TETRIS')) }

    it { expect(cartridge.pretty_inspect).to eq(%(#<Ruby::Gbc::Cartridge "TETRIS", 32768 bytes>\n)) }
  end
end

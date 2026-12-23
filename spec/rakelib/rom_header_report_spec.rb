# frozen_string_literal: true

require_relative '../../rakelib/rom_header_report'

RSpec.describe RomHeaderReport do
  describe '#to_s' do
    subject(:report) { described_class.new(header:, sha256: 'c0ffee') }

    context 'when the cartridge has everything' do
      let(:header) do
        image = RomImage.build(title: 'PM_CRYSTAL', cgb_flag: 0xC0, type: 0x10, rom_size: 0x06, ram_size: 0x03)
        Ruby::Gbc::Cartridge::Header.parse(image)
      end

      let(:lines) do
        <<~REPORT
          Title:    PM_CRYSTAL
          Color:    required
          Mapper:   MBC3 + CLOCK + RAM + BATTERY
          ROM:      2 MiB
          RAM:      32 KiB
          Checksum: right
          SHA-256:  c0ffee
        REPORT
      end

      it { expect(report.to_s).to eq(lines) }
    end

    context 'when the cartridge has only a ROM, and a wrong checksum' do
      let(:header) do
        image = RomImage.build(title: 'TETRIS', replaced_bytes: { 0x014D => 0x00 })
        Ruby::Gbc::Cartridge::Header.parse(image)
      end

      let(:lines) do
        <<~REPORT
          Title:    TETRIS
          Color:    not supported
          Mapper:   ROM ONLY
          ROM:      32 KiB
          RAM:      none
          Checksum: wrong; a real console would not start this game
          SHA-256:  c0ffee
        REPORT
      end

      it { expect(report.to_s).to eq(lines) }
    end

    context 'when the Color is optional' do
      let(:header) { Ruby::Gbc::Cartridge::Header.parse(RomImage.build(cgb_flag: 0x80)) }

      it { expect(report.to_s).to include("Color:    supported, also runs on the original\n") }
    end

    context 'when the ROM is one step short of 1 MiB' do
      let(:header) { Ruby::Gbc::Cartridge::Header.parse(RomImage.build(rom_size: 0x04)) }

      it { expect(report.to_s).to include("ROM:      512 KiB\n") }
    end

    context 'when the ROM has 1 MiB' do
      let(:header) { Ruby::Gbc::Cartridge::Header.parse(RomImage.build(rom_size: 0x05)) }

      it { expect(report.to_s).to include("ROM:      1 MiB\n") }
    end
  end
end

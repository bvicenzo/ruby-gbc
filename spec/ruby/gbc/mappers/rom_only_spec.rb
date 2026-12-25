# frozen_string_literal: true

# A cartridge with no mapper has its ROM directly at $0000-$7FFF: https://gbdev.io/pandocs/nombc.html
RSpec.describe Ruby::Gbc::Mappers::RomOnly do
  describe '#read_rom' do
    subject(:mapper) { described_class.new(cartridge) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(image) }
    let(:image) { RomImage.build(replaced_bytes: { 0x0000 => 0x31, 0x3FFF => 0x32, 0x4000 => 0x33, 0x7FFF => 0x34 }) }

    context 'when the address is $0000, the first of the ROM' do
      it { expect(mapper.read_rom(0x0000)).to eq(0x31) }
    end

    context 'when the address is $3FFF, the last of bank 0' do
      it { expect(mapper.read_rom(0x3FFF)).to eq(0x32) }
    end

    context 'when the address is $4000, the first of bank 1' do
      it { expect(mapper.read_rom(0x4000)).to eq(0x33) }
    end

    context 'when the address is $7FFF, the last of the ROM' do
      it { expect(mapper.read_rom(0x7FFF)).to eq(0x34) }
    end
  end

  # There is no chip to hear the write.
  describe '#write_rom' do
    subject(:mapper) { described_class.new(cartridge) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(replaced_bytes: { 0x2000 => 0x31 })) }

    it 'leaves the ROM as it was' do
      mapper.write_rom(0x2000, 0x02)

      expect(mapper.read_rom(0x2000)).to eq(0x31)
    end
  end

  # Nothing answers, and the lines of the cartridge are pulled to 1: https://gekkio.fi/files/gb-docs/gbctr.pdf, 3.1 and
  # 13.1.
  describe '#read_ram' do
    subject(:mapper) { described_class.new(cartridge) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

    context 'when the address is $A000, the first of the window' do
      it { expect(mapper.read_ram(0xA000)).to eq(0xFF) }
    end

    context 'when the address is $BFFF, the last of the window' do
      it { expect(mapper.read_ram(0xBFFF)).to eq(0xFF) }
    end
  end

  describe '#write_ram' do
    subject(:mapper) { described_class.new(cartridge) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

    it 'keeps nothing' do
      mapper.write_ram(0xA000, 0x12)

      expect(mapper.read_ram(0xA000)).to eq(0xFF)
    end
  end

  describe '#real_time_clock' do
    subject(:mapper) { described_class.new(cartridge) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

    it { expect(mapper.real_time_clock).to be_nil }
  end

  describe '#battery_ram' do
    subject(:mapper) { described_class.new(cartridge) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

    it('is nil, because there is no RAM to keep') { expect(mapper.battery_ram).to be_nil }
  end
end

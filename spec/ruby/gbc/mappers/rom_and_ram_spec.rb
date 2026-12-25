# frozen_string_literal: true

# Up to 8 KiB of RAM at $A000-$BFFF, with no mapper: https://gbdev.io/pandocs/nombc.html. The exact behaviour of these
# cartridges is unknown; the whole window is RAM by plans/02-bus-and-clock.md, decision 3.
RSpec.describe Ruby::Gbc::Mappers::RomAndRam do
  describe '#read_rom' do
    subject(:mapper) { described_class.new(cartridge) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(replaced_bytes: { 0x7FFF => 0x34 })) }

    it('reads the ROM') { expect(mapper.read_rom(0x7FFF)).to eq(0x34) }
  end

  describe '#read_ram' do
    subject(:mapper) { described_class.new(cartridge) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(type: 0x08)) }

    context 'when nothing was written to the address' do
      context 'and it is $A000, the first of the window' do
        it { expect(mapper.read_ram(0xA000)).to eq(0x00) }
      end

      context 'and it is $BFFF, the last of the window' do
        it { expect(mapper.read_ram(0xBFFF)).to eq(0x00) }
      end
    end

    context 'when a byte was written to the address' do
      context 'and it is $A000, the first of the window' do
        before { mapper.write_ram(0xA000, 0x12) }

        it { expect(mapper.read_ram(0xA000)).to eq(0x12) }
      end

      context 'and it is $BFFF, the last of the window' do
        before { mapper.write_ram(0xBFFF, 0x12) }

        it { expect(mapper.read_ram(0xBFFF)).to eq(0x12) }
      end
    end
  end

  describe '#write_ram' do
    subject(:mapper) { described_class.new(cartridge) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(type: 0x08)) }

    it 'changes no other address', :aggregate_failures do
      mapper.write_ram(0xA800, 0x12)

      expect(mapper.read_ram(0xA000)).to eq(0x00)
      expect(mapper.read_ram(0xA7FF)).to eq(0x00)
      expect(mapper.read_ram(0xA801)).to eq(0x00)
      expect(mapper.read_ram(0xBFFF)).to eq(0x00)
    end
  end

  describe '#battery_ram' do
    subject(:mapper) { described_class.new(cartridge) }

    context 'when the cartridge has no battery' do
      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(type: 0x08)) }

      it { expect(mapper.battery_ram).to be_nil }
    end

    context 'when the cartridge has a battery' do
      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(type: 0x09)) }

      it 'is a copy of the RAM, which later writes do not change' do
        mapper.write_ram(0xA001, 7)
        kept = mapper.battery_ram
        mapper.write_ram(0xA001, 8)

        expect(kept).to eq([0, 7, *Array.new(8190, 0)])
      end
    end
  end
end

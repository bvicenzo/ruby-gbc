# frozen_string_literal: true

RSpec.describe Ruby::Gbc::Mappers do
  describe '.build' do
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(image) }

    context 'when we do not have the mapper of the cartridge' do
      let(:image) { RomImage.build(type: 0x06) }

      it 'raises Unsupported naming the type of the cartridge' do
        expect { described_class.build(cartridge) }
          .to raise_error(described_class::Unsupported, 'cartridges of type MBC2 + BATTERY are not supported yet')
      end
    end

    context 'when the cartridge has no mapper' do
      context 'and it is of type $00, ROM ONLY' do
        let(:image) { RomImage.build(type: 0x00) }

        it { expect(described_class.build(cartridge)).to be_an_instance_of(described_class::RomOnly) }
      end

      # The type decides, not the size in the header: plans/02-bus-and-clock.md, decision 3.
      context 'and it is of type $00, ROM ONLY, but declares a RAM size' do
        let(:image) { RomImage.build(type: 0x00, ram_size: 0x02) }

        it { expect(described_class.build(cartridge)).to be_an_instance_of(described_class::RomOnly) }
      end

      context 'and it is of type $08, ROM+RAM' do
        let(:image) { RomImage.build(type: 0x08, ram_size: 0x02) }

        it { expect(described_class.build(cartridge)).to be_an_instance_of(described_class::RomAndRam) }
      end

      context 'and it is of type $08, ROM+RAM, but declares no RAM size' do
        let(:image) { RomImage.build(type: 0x08, ram_size: 0x00) }

        it { expect(described_class.build(cartridge)).to be_an_instance_of(described_class::RomAndRam) }
      end

      context 'and it is of type $09, ROM+RAM+BATTERY' do
        let(:image) { RomImage.build(type: 0x09, ram_size: 0x02) }

        it { expect(described_class.build(cartridge)).to be_an_instance_of(described_class::RomAndRam) }
      end
    end

    context 'when the mapper of the cartridge is MBC1' do
      let(:image) { RomImage.build(type: 0x03) }

      it { expect(described_class.build(cartridge)).to be_an_instance_of(described_class::Mbc1) }
    end

    context 'when the mapper of the cartridge is MBC3' do
      let(:image) { RomImage.build(type: 0x13) }

      it { expect(described_class.build(cartridge)).to be_an_instance_of(described_class::Mbc3) }
    end

    context 'when the mapper of the cartridge is MBC5' do
      let(:image) { RomImage.build(type: 0x1B) }

      it { expect(described_class.build(cartridge)).to be_an_instance_of(described_class::Mbc5) }
    end
  end
end

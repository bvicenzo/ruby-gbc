# frozen_string_literal: true

# The table of codes: https://gbdev.io/pandocs/The_Cartridge_Header.html#0147--cartridge-type
RSpec.describe Ruby::Gbc::Cartridge::Type do
  describe '#features' do
    it 'is frozen, because every cartridge of the type shares it' do
      expect(described_class.from_code(0x03).features).to be_frozen
    end
  end

  describe '#name' do
    context 'when the cartridge has no mapper' do
      context 'and no features' do
        it { expect(described_class.from_code(0x00).name).to eq('ROM ONLY') }
      end

      context 'but has features' do
        it { expect(described_class.from_code(0x09).name).to eq('ROM + RAM + BATTERY') }
      end
    end

    context 'when the cartridge has a mapper' do
      context 'and no features' do
        it { expect(described_class.from_code(0x01).name).to eq('MBC1') }
      end

      context 'and features' do
        it { expect(described_class.from_code(0x10).name).to eq('MBC3 + CLOCK + RAM + BATTERY') }
      end
    end
  end

  describe '.from_code' do
    context 'when the table does not list the code' do
      it 'raises UnsupportedHeader naming the code' do
        expect { described_class.from_code(0x04) }
          .to raise_error(Ruby::Gbc::Cartridge::UnsupportedHeader, 'unknown cartridge type $04')
      end
    end

    context 'when the code is $00, ROM ONLY' do
      it { expect(described_class.from_code(0x00)).to have_attributes(mapper: :rom_only, features: []) }
    end

    context 'when the code is $01, MBC1' do
      it { expect(described_class.from_code(0x01)).to have_attributes(mapper: :mbc1, features: []) }
    end

    context 'when the code is $02, MBC1+RAM' do
      it { expect(described_class.from_code(0x02)).to have_attributes(mapper: :mbc1, features: [:ram]) }
    end

    context 'when the code is $03, MBC1+RAM+BATTERY' do
      it { expect(described_class.from_code(0x03)).to have_attributes(mapper: :mbc1, features: %i[ram battery]) }
    end

    context 'when the code is $05, MBC2' do
      it { expect(described_class.from_code(0x05)).to have_attributes(mapper: :mbc2, features: []) }
    end

    context 'when the code is $06, MBC2+BATTERY' do
      it { expect(described_class.from_code(0x06)).to have_attributes(mapper: :mbc2, features: [:battery]) }
    end

    context 'when the code is $08, ROM+RAM' do
      it { expect(described_class.from_code(0x08)).to have_attributes(mapper: :rom_only, features: [:ram]) }
    end

    context 'when the code is $09, ROM+RAM+BATTERY' do
      it { expect(described_class.from_code(0x09)).to have_attributes(mapper: :rom_only, features: %i[ram battery]) }
    end

    context 'when the code is $0B, MMM01' do
      it { expect(described_class.from_code(0x0B)).to have_attributes(mapper: :mmm01, features: []) }
    end

    context 'when the code is $0C, MMM01+RAM' do
      it { expect(described_class.from_code(0x0C)).to have_attributes(mapper: :mmm01, features: [:ram]) }
    end

    context 'when the code is $0D, MMM01+RAM+BATTERY' do
      it { expect(described_class.from_code(0x0D)).to have_attributes(mapper: :mmm01, features: %i[ram battery]) }
    end

    context 'when the code is $0F, MBC3+TIMER+BATTERY' do
      it { expect(described_class.from_code(0x0F)).to have_attributes(mapper: :mbc3, features: %i[clock battery]) }
    end

    context 'when the code is $10, MBC3+TIMER+RAM+BATTERY' do
      it { expect(described_class.from_code(0x10)).to have_attributes(mapper: :mbc3, features: %i[clock ram battery]) }
    end

    context 'when the code is $11, MBC3' do
      it { expect(described_class.from_code(0x11)).to have_attributes(mapper: :mbc3, features: []) }
    end

    context 'when the code is $12, MBC3+RAM' do
      it { expect(described_class.from_code(0x12)).to have_attributes(mapper: :mbc3, features: [:ram]) }
    end

    context 'when the code is $13, MBC3+RAM+BATTERY' do
      it { expect(described_class.from_code(0x13)).to have_attributes(mapper: :mbc3, features: %i[ram battery]) }
    end

    context 'when the code is $19, MBC5' do
      it { expect(described_class.from_code(0x19)).to have_attributes(mapper: :mbc5, features: []) }
    end

    context 'when the code is $1A, MBC5+RAM' do
      it { expect(described_class.from_code(0x1A)).to have_attributes(mapper: :mbc5, features: [:ram]) }
    end

    context 'when the code is $1B, MBC5+RAM+BATTERY' do
      it { expect(described_class.from_code(0x1B)).to have_attributes(mapper: :mbc5, features: %i[ram battery]) }
    end

    context 'when the code is $1C, MBC5+RUMBLE' do
      it { expect(described_class.from_code(0x1C)).to have_attributes(mapper: :mbc5, features: [:rumble]) }
    end

    context 'when the code is $1D, MBC5+RUMBLE+RAM' do
      it { expect(described_class.from_code(0x1D)).to have_attributes(mapper: :mbc5, features: %i[rumble ram]) }
    end

    context 'when the code is $1E, MBC5+RUMBLE+RAM+BATTERY' do
      it { expect(described_class.from_code(0x1E)).to have_attributes(mapper: :mbc5, features: %i[rumble ram battery]) }
    end

    context 'when the code is $20, MBC6' do
      it { expect(described_class.from_code(0x20)).to have_attributes(mapper: :mbc6, features: []) }
    end

    context 'when the code is $22, MBC7+SENSOR+RUMBLE+RAM+BATTERY' do
      it 'is an MBC7 with every feature its name lists' do
        expect(described_class.from_code(0x22))
          .to have_attributes(mapper: :mbc7, features: %i[sensor rumble ram battery])
      end
    end

    context 'when the code is $FC, POCKET CAMERA' do
      it { expect(described_class.from_code(0xFC)).to have_attributes(mapper: :pocket_camera, features: []) }
    end

    context 'when the code is $FD, BANDAI TAMA5' do
      it { expect(described_class.from_code(0xFD)).to have_attributes(mapper: :tama5, features: []) }
    end

    context 'when the code is $FE, HuC3' do
      it { expect(described_class.from_code(0xFE)).to have_attributes(mapper: :huc3, features: []) }
    end

    context 'when the code is $FF, HuC1+RAM+BATTERY' do
      it { expect(described_class.from_code(0xFF)).to have_attributes(mapper: :huc1, features: %i[ram battery]) }
    end
  end
end

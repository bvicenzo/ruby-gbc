# frozen_string_literal: true

# https://gbdev.io/pandocs/MBC1.html. Plan 08 adds the second register and the two modes.
RSpec.describe Ruby::Gbc::Mappers::Mbc1 do
  describe '#read_rom' do
    subject(:mapper) { described_class.new(cartridge) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(image) }
    # Four banks of 16 KiB, each with its number, plus $A0, in its first and last bytes.
    let(:image) do
      RomImage.build(
        type: 0x01,
        length: 65_536,
        replaced_bytes: {
          0x0000 => 0xA0,
          0x3FFF => 0xA0,
          0x4000 => 0xA1,
          0x7FFF => 0xA1,
          0x8000 => 0xA2,
          0xBFFF => 0xA2,
          0xC000 => 0xA3,
          0xFFFF => 0xA3
        }
      )
    end

    context 'when no bank was chosen' do
      it 'has bank 0 at $0000-$3FFF, and bank 1 at $4000-$7FFF' do
        expect([0x0000, 0x3FFF, 0x4000, 0x7FFF].map { |address| mapper.read_rom(address) })
          .to eq([0xA0, 0xA0, 0xA1, 0xA1])
      end
    end

    context 'when a bank was chosen' do
      context 'and the write was at $2000, the first address of the register' do
        before { mapper.write_rom(0x2000, 0x02) }

        it 'has that bank at $4000-$7FFF, and still bank 0 at $0000-$3FFF' do
          expect([0x0000, 0x3FFF, 0x4000, 0x7FFF].map { |address| mapper.read_rom(address) })
            .to eq([0xA0, 0xA0, 0xA2, 0xA2])
        end
      end

      context 'and the write was at $3FFF, the last address of the register' do
        before { mapper.write_rom(0x3FFF, 0x03) }

        it { expect(mapper.read_rom(0x4000)).to eq(0xA3) }
      end

      context 'and the number is $00' do
        before { mapper.write_rom(0x2000, 0x00) }

        it('has bank 1') { expect(mapper.read_rom(0x4000)).to eq(0xA1) }
      end

      # The register has 5 bits.
      context 'and the number has bits above the fifth' do
        before { mapper.write_rom(0x2000, 0xE2) }

        it('ignores them') { expect(mapper.read_rom(0x4000)).to eq(0xA2) }
      end

      context 'and the number is past the last bank' do
        before { mapper.write_rom(0x2000, 0x07) }

        it('starts again from the first one') { expect(mapper.read_rom(0x4000)).to eq(0xA3) }
      end

      # The rule of bank 0 looks at the 5 bits, before the number is cut to the size of the ROM.
      context 'and the number is past the last bank, and becomes 0' do
        before { mapper.write_rom(0x2000, 0x10) }

        it('has bank 0') { expect(mapper.read_rom(0x4000)).to eq(0xA0) }
      end
    end

    context 'when the write is outside the register' do
      before { mapper.write_rom(0x4000, 0x02) }

      it('keeps the bank') { expect(mapper.read_rom(0x4000)).to eq(0xA1) }
    end

    context 'when the address is read many times' do
      it('creates no object') { expect { mapper.read_rom(0x4000) }.to allocate_nothing }
    end
  end

  describe '#read_ram' do
    subject(:mapper) { described_class.new(cartridge) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(image) }

    context 'when the cartridge has no RAM' do
      let(:image) { RomImage.build(type: 0x01) }

      before do
        mapper.write_rom(0x0000, 0x0A)
        mapper.write_ram(0xA000, 0x12)
      end

      it('reads what is there when nothing answers') { expect(mapper.read_ram(0xA000)).to eq(0xFF) }
    end

    context 'when the cartridge has RAM' do
      let(:image) { RomImage.build(type: 0x02, ram_size: 0x02) }

      context 'but it was never enabled' do
        it { expect(mapper.read_ram(0xA000)).to eq(0xFF) }
      end

      context 'but it was enabled and then disabled' do
        before do
          mapper.write_rom(0x1FFF, 0x0A)
          mapper.write_rom(0x0000, 0x00)
        end

        it { expect(mapper.read_ram(0xA000)).to eq(0xFF) }
      end

      # "Any value with $A in the lower 4 bits".
      context 'and it was enabled' do
        before do
          mapper.write_rom(0x0000, 0x3A)
          mapper.write_ram(0xA000, 0x12)
          mapper.write_ram(0xBFFF, 0x34)
        end

        it 'reads what was written' do
          expect([0xA000, 0xA001, 0xBFFF].map { |address| mapper.read_ram(address) }).to eq([0x12, 0x00, 0x34])
        end
      end
    end
  end

  describe '#write_ram' do
    subject(:mapper) { described_class.new(cartridge) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(type: 0x02, ram_size: 0x02)) }

    context 'when the RAM is disabled' do
      before do
        mapper.write_ram(0xA000, 0x12)
        mapper.write_rom(0x0000, 0x0A)
      end

      it('writes nothing') { expect(mapper.read_ram(0xA000)).to eq(0x00) }
    end
  end
end

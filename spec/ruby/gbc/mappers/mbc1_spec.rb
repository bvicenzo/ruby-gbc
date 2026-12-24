# frozen_string_literal: true

# https://gbdev.io/pandocs/MBC1.html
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

    context 'when the second register was written, and the ROM is too small for it' do
      before do
        mapper.write_rom(0x6000, 0x01)
        mapper.write_rom(0x4000, 0x03)
      end

      it 'makes no difference' do
        expect([0x0000, 0x4000].map { |address| mapper.read_rom(address) }).to eq([0xA0, 0xA1])
      end
    end

    context 'when the address is read many times' do
      it('creates no object') { expect { mapper.read_rom(0x4000) }.to allocate_nothing }
    end
  end

  # The second register, at $4000-$5FFF, and the mode, at $6000-$7FFF, over a ROM that needs them.
  describe '#write_rom' do
    subject(:mapper) { described_class.new(cartridge) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(image) }

    context 'when the ROM has 2 MiB' do
      # The first byte of each bank of these is its number.
      let(:image) do
        RomImage.build(
          type: 0x01,
          rom_size: 0x06,
          length: 0x20_0000,
          replaced_bytes: { 0x10_0000 => 0x40, 0x10_4000 => 0x41, 0x14_8000 => 0x52, 0x1F_C000 => 0x7F }
        )
      end

      context 'and the mode is the simple one' do
        context 'and the second register was written at $4000, its first address' do
          before do
            mapper.write_rom(0x2000, 0x12)
            mapper.write_rom(0x4000, 0x02)
          end

          it 'chooses the 2 high bits of the bank at $4000-$7FFF, and leaves bank 0 at $0000-$3FFF' do
            expect([0x0000, 0x4000].map { |address| mapper.read_rom(address) }).to eq([0x00, 0x52])
          end
        end

        context 'and the second register was written at $5FFF, its last address' do
          before do
            mapper.write_rom(0x2000, 0x1F)
            mapper.write_rom(0x5FFF, 0x03)
          end

          it { expect(mapper.read_rom(0x4000)).to eq(0x7F) }
        end

        # The register has 2 bits.
        context 'and the second register received bits above the second' do
          before do
            mapper.write_rom(0x2000, 0x12)
            mapper.write_rom(0x4000, 0xFE)
          end

          it('ignores them') { expect(mapper.read_rom(0x4000)).to eq(0x52) }
        end

        # "Any attempt to address these ROM banks will select bank $21, $41 and $61 instead."
        context 'and the first register is $00' do
          before do
            mapper.write_rom(0x2000, 0x00)
            mapper.write_rom(0x4000, 0x02)
          end

          it('has the bank after') { expect(mapper.read_rom(0x4000)).to eq(0x41) }
        end
      end

      context 'and the mode is the advanced one' do
        context 'and it was written at $6000, its first address' do
          before do
            mapper.write_rom(0x2000, 0x12)
            mapper.write_rom(0x4000, 0x02)
            mapper.write_rom(0x6000, 0x01)
          end

          it 'uses the second register at $0000-$3FFF too' do
            expect([0x0000, 0x4000].map { |address| mapper.read_rom(address) }).to eq([0x40, 0x52])
          end
        end

        context 'and it was written at $7FFF, its last address' do
          before do
            mapper.write_rom(0x4000, 0x02)
            mapper.write_rom(0x7FFF, 0x01)
          end

          it { expect(mapper.read_rom(0x0000)).to eq(0x40) }
        end
      end

      context 'and the mode went back to the simple one' do
        # The mode has 1 bit.
        before do
          mapper.write_rom(0x4000, 0x02)
          mapper.write_rom(0x6000, 0x01)
          mapper.write_rom(0x6000, 0xFE)
        end

        it('has bank 0 again at $0000-$3FFF') { expect(mapper.read_rom(0x0000)).to eq(0x00) }
      end
    end

    # A collection of games: "MBC1M" in Pan Docs.
    context 'when the ROM has 1 MiB, and the logo again in bank $10' do
      let(:image) do
        numbers = { 0x4_0000 => 0x10, 0x8_0000 => 0x20, 0x8_4000 => 0x21, 0x8_8000 => 0x22 }
        second_logo = RomImage::LOGO.bytes.each_with_index.to_h { |byte, position| [0x4_0104 + position, byte] }

        RomImage.build(type: 0x01, rom_size: 0x05, length: 0x10_0000, replaced_bytes: numbers.merge(second_logo))
      end

      before { mapper.write_rom(0x4000, 0x02) }

      context 'and the mode is the advanced one' do
        before { mapper.write_rom(0x6000, 0x01) }

        it('has at $0000-$3FFF the game of the second register') { expect(mapper.read_rom(0x0000)).to eq(0x20) }
      end

      context 'and the first register has its fifth bit on' do
        before { mapper.write_rom(0x2000, 0x12) }

        it('ignores that bit') { expect(mapper.read_rom(0x4000)).to eq(0x22) }
      end

      # The rule of bank 0 still looks at the 5 bits.
      context 'and the first register is $00' do
        before { mapper.write_rom(0x2000, 0x00) }

        it('has the bank after') { expect(mapper.read_rom(0x4000)).to eq(0x21) }
      end

      context 'and the first register is $10' do
        before { mapper.write_rom(0x2000, 0x10) }

        it('has the first bank of the game') { expect(mapper.read_rom(0x4000)).to eq(0x20) }
      end
    end

    context 'when the ROM has 1 MiB, and no logo in bank $10' do
      let(:image) do
        RomImage.build(type: 0x01, rom_size: 0x05, length: 0x10_0000, replaced_bytes: { 0x4_8000 => 0x12 })
      end

      it 'uses the 5 bits of the first register' do
        mapper.write_rom(0x2000, 0x12)

        expect(mapper.read_rom(0x4000)).to eq(0x12)
      end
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

    # plans/08-mbc1.md, decision 3
    context 'when the type of the cartridge has RAM, and the header gives it no size' do
      let(:image) { RomImage.build(type: 0x02, ram_size: 0x00) }

      before do
        mapper.write_rom(0x0000, 0x0A)
        mapper.write_ram(0xBFFF, 0x34)
      end

      it('has 8 KiB') { expect([0xBFFF, 0xAFFF].map { |address| mapper.read_ram(address) }).to eq([0x34, 0x00]) }
    end

    # plans/08-mbc1.md, decision 2
    context 'when the cartridge has 2 KiB of RAM' do
      let(:image) { RomImage.build(type: 0x02, ram_size: 0x01) }

      before do
        mapper.write_rom(0x0000, 0x0A)
        mapper.write_ram(0xA001, 0x12)
      end

      it 'repeats them 4 times in the window' do
        expect([0xA001, 0xA801, 0xB001, 0xB801].map { |address| mapper.read_ram(address) }).to eq([0x12] * 4)
      end
    end

    context 'when the cartridge has 32 KiB of RAM' do
      let(:image) { RomImage.build(type: 0x02, ram_size: 0x03) }

      before do
        mapper.write_rom(0x0000, 0x0A)
        mapper.write_rom(0x6000, 0x01)
        mapper.write_ram(0xA000, 0x10)
        mapper.write_rom(0x4000, 0x03)
        mapper.write_ram(0xA000, 0x13)
      end

      context 'and the mode is the advanced one' do
        it 'has the bank of the second register', :aggregate_failures do
          expect(mapper.read_ram(0xA000)).to eq(0x13)
          mapper.write_rom(0x4000, 0x00)
          expect(mapper.read_ram(0xA000)).to eq(0x10)
        end
      end

      context 'and the mode is the simple one' do
        before { mapper.write_rom(0x6000, 0x00) }

        it('has bank 0, whatever the second register says') { expect(mapper.read_ram(0xA000)).to eq(0x10) }
      end
    end

    context 'when the cartridge has 8 KiB of RAM, and the second register chooses another bank' do
      let(:image) { RomImage.build(type: 0x02, ram_size: 0x02) }

      before do
        mapper.write_rom(0x0000, 0x0A)
        mapper.write_rom(0x6000, 0x01)
        mapper.write_ram(0xA000, 0x10)
        mapper.write_rom(0x4000, 0x02)
      end

      it('stays in the only one') { expect(mapper.read_ram(0xA000)).to eq(0x10) }
    end

    context 'when the address is read many times' do
      let(:image) { RomImage.build(type: 0x02, ram_size: 0x02) }

      before { mapper.write_rom(0x0000, 0x0A) }

      it('creates no object') { expect { mapper.read_ram(0xA000) }.to allocate_nothing }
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

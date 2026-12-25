# frozen_string_literal: true

# https://gbdev.io/pandocs/MBC5.html
RSpec.describe Ruby::Gbc::Mappers::Mbc5 do
  describe '#read_rom' do
    subject(:mapper) { described_class.new(cartridge) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(image) }
    let(:image) do
      RomImage.build(type: 0x19, length: 65_536, replaced_bytes: { 0x3FFF => 0xA0, 0x4000 => 0xA1, 0x7FFF => 0xA1 })
    end

    # https://gekkio.fi/files/gb-docs/gbctr.pdf, 18.1: the register of the bank starts at 1.
    context 'when no register was written' do
      it 'has bank 0 at $0000-$3FFF, and bank 1 at $4000-$7FFF' do
        expect([0x3FFF, 0x4000, 0x7FFF].map { |address| mapper.read_rom(address) }).to eq([0xA0, 0xA1, 0xA1])
      end
    end

    context 'when the address is read many times' do
      it('creates no object') { expect { mapper.read_rom(0x4000) }.to allocate_nothing }
    end
  end

  describe '#write_rom' do
    subject(:mapper) { described_class.new(cartridge) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(image) }

    context 'when the ROM has 8 MiB, which are 512 banks' do
      let(:image) do
        first_banks = { 0x0000 => 0xA0, 0x4000 => 0xA1, 0x20 * 0x4000 => 0x20 }
        banks_around_the_ninth_bit = { 0xFF * 0x4000 => 0xFF, 0x100 * 0x4000 => 0xB0, 0x1FF * 0x4000 => 0xBF }
        replaced_bytes = first_banks.merge(banks_around_the_ninth_bit)

        RomImage.build(type: 0x19, rom_size: 0x08, length: 0x80_0000, replaced_bytes:)
      end

      context 'and the 8 low bits of the bank are written at $2000, their first address' do
        before { mapper.write_rom(0x2000, 0x20) }

        it 'puts that bank at $4000-$7FFF, and leaves bank 0 at $0000-$3FFF' do
          expect([0x0000, 0x4000].map { |address| mapper.read_rom(address) }).to eq([0xA0, 0x20])
        end
      end

      context 'and the 8 low bits of the bank are written at $2FFF, their last address' do
        before { mapper.write_rom(0x2FFF, 0xFF) }

        it { expect(mapper.read_rom(0x4000)).to eq(0xFF) }
      end

      # "Writing 0 will indeed give bank 0 on MBC5, unlike other MBCs."
      context 'and the bank is 0' do
        before { mapper.write_rom(0x2000, 0x00) }

        it('puts bank 0 there') { expect(mapper.read_rom(0x4000)).to eq(0xA0) }
      end

      context 'and the ninth bit of the bank is written at $3000, its first address' do
        before do
          mapper.write_rom(0x2000, 0x00)
          mapper.write_rom(0x3000, 0x01)
        end

        it('adds 256 to the number') { expect(mapper.read_rom(0x4000)).to eq(0xB0) }
      end

      context 'and the ninth bit of the bank is written at $3FFF, its last address' do
        before do
          mapper.write_rom(0x3FFF, 0x01)
          mapper.write_rom(0x2000, 0xFF)
        end

        it('stays when the others change') { expect(mapper.read_rom(0x4000)).to eq(0xBF) }
      end

      # The other 8 bits start at 1, not at 0.
      context 'and only the ninth bit is written, as 0' do
        before { mapper.write_rom(0x3000, 0x00) }

        it('stays in bank 1') { expect(mapper.read_rom(0x4000)).to eq(0xA1) }
      end

      context 'and the ninth bit is written with others that are on' do
        before do
          mapper.write_rom(0x2000, 0x20)
          mapper.write_rom(0x3000, 0xFE)
        end

        it('ignores those') { expect(mapper.read_rom(0x4000)).to eq(0x20) }
      end
    end

    context 'when the bank is past the last one' do
      let(:image) { RomImage.build(type: 0x19, rom_size: 0x01, length: 65_536, replaced_bytes: { 0x8000 => 0xA2 }) }

      before { mapper.write_rom(0x2000, 0x06) }

      it('starts again from the first one') { expect(mapper.read_rom(0x4000)).to eq(0xA2) }
    end

    context 'when the write is at $6000-$7FFF, where there is no register' do
      let(:image) do
        RomImage.build(type: 0x1A, ram_size: 0x03, length: 65_536, replaced_bytes: { 0x4000 => 0xA1, 0x8000 => 0xA2 })
      end

      before do
        mapper.write_rom(0x0000, 0x0A)
        mapper.write_ram(0xA000, 0x10)
        mapper.write_rom(0x6000, 0x02)
        mapper.write_rom(0x7FFF, 0x02)
      end

      it('changes nothing') do
        expect([mapper.read_rom(0x4000), mapper.read_ram(0xA000)]).to eq([0xA1, 0x10])
      end
    end
  end

  describe '#read_ram' do
    subject(:mapper) { described_class.new(cartridge) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(image) }

    context 'when the cartridge has no RAM' do
      let(:image) { RomImage.build(type: 0x19) }

      before { mapper.write_rom(0x0000, 0x0A) }

      it('reads what is there when nothing answers') { expect(mapper.read_ram(0xA000)).to eq(0xFF) }
    end

    context 'when the cartridge has 128 KiB of RAM, which are 16 banks' do
      let(:image) { RomImage.build(type: 0x1A, ram_size: 0x04) }

      context 'but it was never enabled' do
        it { expect(mapper.read_ram(0xA000)).to eq(0xFF) }
      end

      # "Only 0b00001010 enables RAM access, and all other values (including 0b10001010 for example) disable access":
      # https://gekkio.fi/files/gb-docs/gbctr.pdf, 18.1. Pan Docs disagrees (plans/17-mbc3-and-mbc5.md, decision 2).
      context 'but it received a value that only ends in $A' do
        before do
          mapper.write_rom(0x0000, 0x0A)
          mapper.write_rom(0x0000, 0x8A)
        end

        it { expect(mapper.read_ram(0xA000)).to eq(0xFF) }
      end

      context 'and it was enabled at $1FFF, the last address of the switch' do
        before { mapper.write_rom(0x1FFF, 0x0A) }

        it { expect(mapper.read_ram(0xA000)).to eq(0x00) }
      end

      context 'and the last bank is chosen after the eighth' do
        before do
          mapper.write_rom(0x0000, 0x0A)
          mapper.write_rom(0x4000, 0x07)
          mapper.write_ram(0xA000, 0x17)
          mapper.write_rom(0x4000, 0x0F)
        end

        it('is another bank') { expect(mapper.read_ram(0xA000)).to eq(0x00) }
      end

      context 'and the bank is chosen at $4000, the first address of its register' do
        before do
          mapper.write_rom(0x0000, 0x0A)
          mapper.write_ram(0xA000, 0x10)
          mapper.write_rom(0x4000, 0x0F)
          mapper.write_ram(0xA000, 0x1F)
        end

        it('has that bank') { expect(mapper.read_ram(0xA000)).to eq(0x1F) }

        it 'has the first again when the register goes back to 0, and ignores the 4 high bits' do
          mapper.write_rom(0x5FFF, 0xF0)

          expect(mapper.read_ram(0xA000)).to eq(0x10)
        end
      end
    end

    # "Bit 3 of the RAM Bank register is connected to the Rumble circuitry instead of the RAM chip."
    context 'when the cartridge has a motor, and the bit that drives it is on' do
      let(:image) { RomImage.build(type: 0x1D, ram_size: 0x04) }

      before do
        mapper.write_rom(0x0000, 0x0A)
        mapper.write_rom(0x4000, 0x05)
        mapper.write_ram(0xA000, 0x15)
        mapper.write_rom(0x4000, 0x01)
        mapper.write_ram(0xA000, 0x11)
        mapper.write_rom(0x4000, 0x0D)
      end

      it('stays in the same bank') { expect(mapper.read_ram(0xA000)).to eq(0x15) }
    end
  end

  describe '#real_time_clock' do
    subject(:mapper) { described_class.new(cartridge) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(type: 0x19)) }

    it { expect(mapper.real_time_clock).to be_nil }
  end
end

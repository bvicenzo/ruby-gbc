# frozen_string_literal: true

# https://gbdev.io/pandocs/MBC3.html
RSpec.describe Ruby::Gbc::Mappers::Mbc3 do
  describe '#read_rom' do
    subject(:mapper) { described_class.new(cartridge) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(image) }
    let(:image) do
      RomImage.build(type: 0x11, length: 65_536, replaced_bytes: { 0x3FFF => 0xA0, 0x4000 => 0xA1, 0x7FFF => 0xA1 })
    end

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

    context 'when the ROM has 2 MiB, which are 128 banks' do
      let(:image) do
        numbers = { 0x0000 => 0xA0, 0x4000 => 0xA1, 0x20 * 0x4000 => 0x20, 0x7F * 0x4000 => 0x7F }

        RomImage.build(type: 0x11, rom_size: 0x06, length: 0x20_0000, replaced_bytes: numbers)
      end

      # "Same as for MBC1, except that accessing banks $20, $40, and $60 is supported now."
      context 'and the bank is written at $2000, the first address of its register' do
        before { mapper.write_rom(0x2000, 0x20) }

        it 'puts that bank at $4000-$7FFF, and leaves bank 0 at $0000-$3FFF' do
          expect([0x0000, 0x4000].map { |address| mapper.read_rom(address) }).to eq([0xA0, 0x20])
        end
      end

      context 'and the bank is written at $3FFF, the last address of its register' do
        before { mapper.write_rom(0x3FFF, 0x7F) }

        it { expect(mapper.read_rom(0x4000)).to eq(0x7F) }
      end

      context 'and the bank is 0' do
        before { mapper.write_rom(0x2000, 0x00) }

        it('puts bank 1 there') { expect(mapper.read_rom(0x4000)).to eq(0xA1) }
      end

      # The register has 7 bits, and they are all 0 in $80.
      context 'and the bank has the eighth bit on' do
        before { mapper.write_rom(0x2000, 0x80) }

        it('ignores that bit') { expect(mapper.read_rom(0x4000)).to eq(0xA1) }
      end
    end

    # https://gbdev.io/pandocs/MBC3.html#mbc30: a variant that reaches twice as much of both memories.
    context 'when the ROM has 4 MiB, which only a MBC30 reaches' do
      let(:image) do
        numbers = { 0x80 * 0x4000 => 0x80, 0xFF * 0x4000 => 0xFF }

        RomImage.build(type: 0x11, rom_size: 0x07, length: 0x40_0000, replaced_bytes: numbers)
      end

      before { mapper.write_rom(0x2000, 0x80) }

      it('uses the eighth bit too') { expect(mapper.read_rom(0x4000)).to eq(0x80) }
    end

    context 'when the write is at $6000-$7FFF, the register that latches the clock' do
      let(:image) do
        RomImage.build(type: 0x12, ram_size: 0x03, length: 65_536, replaced_bytes: { 0x4000 => 0xA1, 0x8000 => 0xA2 })
      end

      before do
        mapper.write_rom(0x0000, 0x0A)
        mapper.write_ram(0xA000, 0x10)
        mapper.write_rom(0x6000, 0x02)
        mapper.write_rom(0x7FFF, 0x02)
      end

      it('changes no bank') { expect([mapper.read_rom(0x4000), mapper.read_ram(0xA000)]).to eq([0xA1, 0x10]) }
    end

    context 'when the cartridge has a clock, and 0 and 1 are written at $6000-$7FFF' do
      let(:image) { RomImage.build(type: 0x0F) }

      before do
        mapper.real_time_clock.follow(instance_double(Ruby::Gbc::Bus, elapsed_dots: 0))
        mapper.real_time_clock.restore(registers: [1, 2, 3, 4, 0], latched: [0, 0, 0, 0, 0])
        mapper.write_rom(0x6000, 0x00)
        mapper.write_rom(0x7FFF, 0x01)
      end

      it('latches the time') { expect(mapper.real_time_clock.latched).to eq([1, 2, 3, 4, 0]) }
    end
  end

  describe '#read_ram' do
    subject(:mapper) { described_class.new(cartridge) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(image) }

    context 'when the cartridge has no RAM and no clock' do
      let(:image) { RomImage.build(type: 0x11) }

      before { mapper.write_rom(0x0000, 0x0A) }

      it('reads what is there when nothing answers') { expect(mapper.read_ram(0xA000)).to eq(0xFF) }
    end

    context 'when the cartridge has 32 KiB of RAM' do
      let(:image) { RomImage.build(type: 0x12, ram_size: 0x03) }

      context 'but it was never enabled' do
        it { expect(mapper.read_ram(0xA000)).to eq(0xFF) }
      end

      context 'but it was enabled and disabled' do
        before do
          mapper.write_rom(0x0000, 0x0A)
          mapper.write_rom(0x0000, 0x00)
        end

        it { expect(mapper.read_ram(0xA000)).to eq(0xFF) }
      end

      # As in MBC1, only the 4 low bits count.
      context 'and it was enabled at $1FFF, the last address of the switch' do
        before { mapper.write_rom(0x1FFF, 0x3A) }

        it { expect(mapper.read_ram(0xA000)).to eq(0x00) }
      end

      context 'and another bank is chosen' do
        before do
          mapper.write_rom(0x0000, 0x0A)
          mapper.write_ram(0xA000, 0x10)
          mapper.write_rom(0x4000, 0x03)
          mapper.write_ram(0xA000, 0x13)
        end

        it('has that bank') { expect(mapper.read_ram(0xA000)).to eq(0x13) }

        it 'has the first again when the register goes back to 0' do
          mapper.write_rom(0x5FFF, 0x00)

          expect(mapper.read_ram(0xA000)).to eq(0x10)
        end
      end

      context 'and the bank was chosen before it was enabled' do
        before do
          mapper.write_rom(0x0000, 0x0A)
          mapper.write_ram(0xA000, 0x10)
          mapper.write_rom(0x0000, 0x00)
          mapper.write_rom(0x4000, 0x01)
        end

        it 'stays disabled, and has that bank once it is enabled', :aggregate_failures do
          expect(mapper.read_ram(0xA000)).to eq(0xFF)
          mapper.write_rom(0x0000, 0x0A)
          expect(mapper.read_ram(0xA000)).to eq(0x00)
        end
      end

      # With no clock in the cartridge, only the bits that the RAM needs are connected. SameBoy does the same
      # (https://github.com/LIJI32/SameBoy/blob/master/Core/memory.c, read_mbc_ram).
      context 'and a bank was chosen, but it was never enabled' do
        before { mapper.write_rom(0x4000, 0x01) }

        it { expect(mapper.read_ram(0xA000)).to eq(0xFF) }
      end

      context 'and a register of the clock is chosen, though there is none' do
        before do
          mapper.write_rom(0x0000, 0x0A)
          mapper.write_ram(0xA000, 0x10)
          mapper.write_rom(0x4000, 0x08)
        end

        it('has a bank of the RAM') { expect(mapper.read_ram(0xA000)).to eq(0x10) }
      end

      context 'and the address is read many times' do
        before { mapper.write_rom(0x0000, 0x0A) }

        it('creates no object') { expect { mapper.read_ram(0xA000) }.to allocate_nothing }
      end
    end

    # Pokémon Red has this type.
    context 'when the cartridge has a battery, but no clock' do
      let(:image) { RomImage.build(type: 0x13, ram_size: 0x03) }

      before do
        mapper.write_rom(0x0000, 0x0A)
        mapper.write_ram(0xA000, 0x10)
        mapper.write_rom(0x4000, 0x08)
      end

      it('has a bank of the RAM where the clock would be') { expect(mapper.read_ram(0xA000)).to eq(0x10) }
    end

    context 'when the cartridge has a clock and 2 KiB of RAM' do
      let(:image) { RomImage.build(type: 0x10, ram_size: 0x01) }

      before do
        mapper.write_rom(0x0000, 0x0A)
        mapper.write_ram(0xA000, 0x42)
      end

      it('repeats it in the window') { expect(mapper.read_ram(0xA800)).to eq(0x42) }
    end

    context 'when the cartridge has a clock and 8 KiB of RAM' do
      let(:image) { RomImage.build(type: 0x10, ram_size: 0x02) }

      before do
        mapper.write_rom(0x0000, 0x0A)
        mapper.write_ram(0xA000, 0x42)
        mapper.write_rom(0x4000, 0x03)
      end

      it('starts again from the first bank') { expect(mapper.read_ram(0xA000)).to eq(0x42) }
    end

    context 'when the cartridge has a clock and 32 KiB of RAM' do
      let(:image) { RomImage.build(type: 0x10, ram_size: 0x03) }

      before do
        mapper.real_time_clock.follow(instance_double(Ruby::Gbc::Bus, elapsed_dots: 0))
        mapper.real_time_clock.restore(registers: [1, 2, 3, 4, 0], latched: [51, 52, 13, 54, 1])
        mapper.write_rom(0x0000, 0x0A)
        mapper.write_ram(0xA000, 0x10)
      end

      context 'and its first register is chosen, the seconds' do
        before do
          mapper.write_rom(0x4000, 0x08)
          mapper.write_ram(0xA000, 0x33)
        end

        it('reads the latched copy at any address', :aggregate_failures) do
          expect(mapper.read_ram(0xA000)).to eq(51)
          expect(mapper.read_ram(0xBFFF)).to eq(51)
        end

        it('wrote in the clock') { expect(mapper.real_time_clock.registers).to eq([0x33, 2, 3, 4, 0]) }

        it 'reads what is there when nothing answers once it is disabled' do
          mapper.write_rom(0x0000, 0x00)

          expect(mapper.read_ram(0xA000)).to eq(0xFF)
        end

        it 'did not write in the RAM' do
          mapper.write_rom(0x4000, 0x00)

          expect(mapper.read_ram(0xA000)).to eq(0x10)
        end
      end

      context 'and its last register is chosen, the high bit of the days' do
        before { mapper.write_rom(0x4000, 0x0C) }

        it { expect(mapper.read_ram(0xA000)).to eq(0x01) }
      end

      # On SameBoy, what the wires had before, which soon becomes $FF (plans/17-mbc3-and-mbc5.md, decision 5).
      context 'and the number is past the last register of the clock' do
        before { mapper.write_rom(0x4000, 0x0D) }

        it { expect(mapper.read_ram(0xA000)).to eq(0xFF) }
      end

      context 'and the number is past the last bank that the chip reaches' do
        before { mapper.write_rom(0x4000, 0x04) }

        it { expect(mapper.read_ram(0xA000)).to eq(0xFF) }
      end

      # The register has 4 bits (https://github.com/LIJI32/SameBoy/blob/master/Core/gb.h, mbc3).
      context 'and the 4 high bits of the number are on' do
        before { mapper.write_rom(0x4000, 0xF0) }

        it('ignores them') { expect(mapper.read_ram(0xA000)).to eq(0x10) }
      end
    end

    context 'when the cartridge has a clock, 32 KiB of RAM and a ROM that only an MBC30 reaches' do
      let(:image) { RomImage.build(type: 0x10, ram_size: 0x03, rom_size: 0x07, length: 0x40_0000) }

      before do
        mapper.write_rom(0x0000, 0x0A)
        mapper.write_ram(0xA000, 0x10)
        mapper.write_rom(0x4000, 0x04)
      end

      it('starts again from the first bank') { expect(mapper.read_ram(0xA000)).to eq(0x10) }
    end

    # More than any chip of this family reaches, so the header is wrong.
    context 'when the cartridge has a clock and 128 KiB of RAM' do
      let(:image) { RomImage.build(type: 0x10, ram_size: 0x04) }

      before do
        mapper.write_rom(0x0000, 0x0A)
        mapper.write_rom(0x4000, 0x0D)
      end

      it('has no bank past the clock') { expect(mapper.read_ram(0xA000)).to eq(0xFF) }
    end

    # Pan Docs: the MBC30 has 64 KiB of RAM, which are 8 banks.
    context 'when the cartridge has a clock and 64 KiB of RAM' do
      let(:image) { RomImage.build(type: 0x10, ram_size: 0x05) }

      before do
        mapper.write_rom(0x0000, 0x0A)
        mapper.write_rom(0x4000, 0x07)
        mapper.write_ram(0xA000, 0x17)
        mapper.write_rom(0x4000, 0x03)
        mapper.write_ram(0xA000, 0x13)
        mapper.write_rom(0x4000, 0x07)
      end

      it('has the eighth bank, which is not the fourth') { expect(mapper.read_ram(0xA000)).to eq(0x17) }
    end
  end

  describe '#real_time_clock' do
    subject(:mapper) { described_class.new(cartridge) }

    context 'when the cartridge has no clock' do
      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(type: 0x13, ram_size: 0x03)) }

      it { expect(mapper.real_time_clock).to be_nil }
    end

    context 'when the cartridge has one' do
      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(type: 0x10, ram_size: 0x03)) }

      it { expect(mapper.real_time_clock).to be_a(Ruby::Gbc::Mappers::RealTimeClock) }
    end
  end

  describe '#battery_ram' do
    subject(:mapper) { described_class.new(cartridge) }

    context 'when the cartridge has a battery for its clock, but no RAM' do
      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(type: 0x0F)) }

      # So that there is a save for the time.
      it('is empty') { expect(mapper.battery_ram).to eq([]) }
    end

    context 'when the cartridge has RAM, but no battery' do
      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(type: 0x12, ram_size: 0x03)) }

      it { expect(mapper.battery_ram).to be_nil }
    end

    context 'when the cartridge has both' do
      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(type: 0x13, ram_size: 0x03)) }

      before do
        mapper.write_rom(0x0000, 0x0A)
        mapper.write_rom(0x4000, 3)
        mapper.write_ram(0xBFFF, 7)
        mapper.write_rom(0x0000, 0x00)
      end

      it 'has all the banks, one after the other, even with the RAM disabled' do
        expect(mapper.battery_ram).to eq([*Array.new(32_767, 0), 7])
      end
    end
  end

  describe '#battery_ram=' do
    subject(:mapper) { described_class.new(cartridge) }

    context 'when the battery keeps only a clock' do
      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(type: 0x0F)) }

      it('takes the empty RAM of its save') { expect { mapper.battery_ram = [] }.not_to raise_error }
    end

    context 'when there are more or fewer bytes than the RAM has' do
      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(type: 0x13, ram_size: 0x02)) }

      it 'raises an error, and keeps the RAM as it was', :aggregate_failures do
        expect { mapper.battery_ram = [1, 2] }.to raise_error(ArgumentError, 'the RAM has 8192 bytes, and not 2')
        expect(mapper.battery_ram).to eq(Array.new(8192, 0))
      end
    end

    context 'when there are as many bytes as the RAM has' do
      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(type: 0x13, ram_size: 0x02)) }
      let(:kept) { Array.new(8192, 5) }

      it 'copies them to where the console reads them, and lets go of the ones given', :aggregate_failures do
        mapper.battery_ram = kept
        mapper.write_rom(0x0000, 0x0A)

        expect(mapper.read_ram(0xA000)).to eq(5)
        expect { mapper.write_ram(0xA000, 9) }.not_to change(kept, :first)
      end
    end
  end
end

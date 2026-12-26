# frozen_string_literal: true

# https://gekkio.fi/files/gb-docs/gbctr.pdf, 8 and 8.1, for the DMG, and
# https://gbdev.io/pandocs/Power_Up_Sequence.html for the two parts of that of the Color.
RSpec.describe Ruby::Gbc::BootRom::Overlay do
  describe '#read_rom' do
    subject(:overlay) { described_class.new(boot_rom:, mapper:) }

    let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomOnly, read_rom: 0xCA) }

    context 'when the boot ROM is that of the DMG' do
      let(:boot_rom) { Array.new(0x100, 0xB0) }

      it 'is the boot ROM in the first 256 bytes, and the cartridge after them' do
        expect([0x0000, 0x00FF, 0x0100, 0x0200, 0x7FFF].map { |address| overlay.read_rom(address) })
          .to eq([0xB0, 0xB0, 0xCA, 0xCA, 0xCA])
      end
    end

    context 'when the boot ROM is that of the Color' do
      let(:boot_rom) { Array.new(0x900, 0xB0) }

      it 'is the boot ROM in its two parts, and the cartridge between them and after them' do
        expect([0x00FF, 0x0100, 0x01FF, 0x0200, 0x08FF, 0x0900].map { |address| overlay.read_rom(address) })
          .to eq([0xB0, 0xCA, 0xCA, 0xB0, 0xB0, 0xCA])
      end
    end
  end

  describe '#write_rom' do
    subject(:overlay) { described_class.new(boot_rom: Array.new(0x100, 0xB0), mapper:) }

    let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomOnly, write_rom: nil) }

    context 'when the boot ROM is at the address' do
      before { overlay.write_rom(0x00FF, 0x0A) }

      it('is not seen by the cartridge') { expect(mapper).not_to have_received(:write_rom) }
    end

    context 'when the cartridge is at the address' do
      before { overlay.write_rom(0x0100, 0x0A) }

      it('reaches it') { expect(mapper).to have_received(:write_rom).with(0x0100, 0x0A) }
    end
  end

  describe '#read_ram' do
    subject(:overlay) { described_class.new(boot_rom: Array.new(0x100, 0xB0), mapper:) }

    let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomOnly, read_ram: 0xCA) }

    it 'is that of the cartridge', :aggregate_failures do
      expect(overlay.read_ram(0xA000)).to eq(0xCA)
      expect(mapper).to have_received(:read_ram).with(0xA000)
    end
  end

  describe '#write_ram' do
    subject(:overlay) { described_class.new(boot_rom: Array.new(0x100, 0xB0), mapper:) }

    let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomOnly, write_ram: nil) }

    it 'reaches the cartridge' do
      overlay.write_ram(0xA000, 0x0A)

      expect(mapper).to have_received(:write_ram).with(0xA000, 0x0A)
    end
  end

  describe '#read' do
    subject(:overlay) { described_class.new(boot_rom: Array.new(0x100, 0xB0), mapper:) }

    let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomOnly) }

    it('says that the boot ROM is mapped, with 1 in the bits with no use') { expect(overlay.read(0xFF50)).to eq(0xFE) }
  end

  describe '#write' do
    let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomOnly) }
    let(:boot_rom) { Array.new(0x100, 0xB0) }

    context 'when the bit 0 is off' do
      it 'changes nothing' do
        expect { |hand_over| described_class.new(boot_rom:, mapper:, &hand_over).write(0xFF50, 0xFE) }
          .not_to yield_control
      end
    end

    context 'when the bit 0 is on' do
      it 'hands the console over' do
        expect { |hand_over| described_class.new(boot_rom:, mapper:, &hand_over).write(0xFF50, 0x11) }
          .to yield_control.once
      end
    end
  end
end

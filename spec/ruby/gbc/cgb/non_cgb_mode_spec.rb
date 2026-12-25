# frozen_string_literal: true

# https://gbdev.io/pandocs/CGB_Registers.html#unlocking-enhancements--compatibility-mode
RSpec.describe Ruby::Gbc::Cgb::NonCgbMode do
  # https://gbdev.io/pandocs/Power_Up_Sequence.html#cpu-registers, the column CGB (DMG mode).
  describe '.registers_after_boot' do
    let(:header) { Ruby::Gbc::Cartridge::Header.parse(RomImage.build) }

    it 'tells the game that this is a Color, with $11 in the accumulator' do
      expect(described_class.registers_after_boot(header)).to eq(
        Ruby::Gbc::Cpu::Registers.new(
          accumulator: 0x11,
          flags: 0x80,
          register_b: 0x00,
          register_c: 0x00,
          register_d: 0x00,
          register_e: 0x08,
          register_h: 0x00,
          register_l: 0x7C,
          stack_pointer: 0xFFFE,
          program_counter: 0x0100
        )
      )
    end
  end

  # Mooneye's `bits/unused_hwio-C` and `boot_hwio-C`: https://github.com/Gekkio/mooneye-test-suite/tree/main/misc
  describe '.own_registers' do
    let(:registers) { described_class.own_registers(bus:, ppu:) }

    let(:bus) { instance_double(Ruby::Gbc::Bus, select_work_ram_bank: nil) }
    let(:ppu) { instance_double(Ruby::Gbc::Ppu, video_memory:) }
    let(:video_memory) { instance_double(Ruby::Gbc::Ppu::VideoMemory, select_bank: nil) }

    before { registers.each { |address, register| register.write(address, 0xFF) } }

    it 'has only the ones that this mode leaves' do
      expect(registers.to_h { |address, register| [address, register.read(address)] }).to eq(
        0xFF4F => 0xFE,
        0xFF68 => 0xC8,
        0xFF6A => 0xD0,
        0xFF72 => 0xFF,
        0xFF73 => 0xFF,
        0xFF75 => 0xFF,
        0xFF76 => 0x00,
        0xFF77 => 0x00
      )
    end

    it 'never changes the banks', :aggregate_failures do
      expect(video_memory).not_to have_received(:select_bank)
      expect(bus).not_to have_received(:select_work_ram_bank)
    end
  end
end

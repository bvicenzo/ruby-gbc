# frozen_string_literal: true

RSpec.describe Ruby::Gbc::Dmg do
  # https://gbdev.io/pandocs/Power_Up_Sequence.html#cpu-registers, the column DMG. H and C are what is left of the last
  # sum of the boot ROM, at $00F9 of https://gbdev.gg8.se/wiki/articles/Gameboy_Bootstrap_ROM, which adds the checksum
  # and gives $00 (plans/05-cpu-control-flow.md, decision 4).
  describe '.registers_after_boot' do
    let(:header) { Ruby::Gbc::Cartridge::Header.parse(image) }

    context 'when the checksum of the header is $00' do
      let(:image) { RomImage.build(replaced_bytes: { 0x014D => 0x00 }) }

      it 'gives them with the half-carry and the carry flags off' do
        expect(described_class.registers_after_boot(header)).to eq(
          Ruby::Gbc::Cpu::Registers.new(
            accumulator: 0x01,
            flags: 0x80,
            register_b: 0x00,
            register_c: 0x13,
            register_d: 0x00,
            register_e: 0xD8,
            register_h: 0x01,
            register_l: 0x4D,
            stack_pointer: 0xFFFE,
            program_counter: 0x0100
          )
        )
      end
    end

    context 'when only the high 4 bits of the checksum are on' do
      let(:image) { RomImage.build(replaced_bytes: { 0x014D => 0x20 }) }

      it 'gives them with the half-carry flag off and the carry flag on' do
        expect(described_class.registers_after_boot(header)).to eq(
          Ruby::Gbc::Cpu::Registers.new(
            accumulator: 0x01,
            flags: 0x90,
            register_b: 0x00,
            register_c: 0x13,
            register_d: 0x00,
            register_e: 0xD8,
            register_h: 0x01,
            register_l: 0x4D,
            stack_pointer: 0xFFFE,
            program_counter: 0x0100
          )
        )
      end
    end

    context 'when some of the low 4 bits of the checksum are on' do
      let(:image) { RomImage.build(replaced_bytes: { 0x014D => 0x01 }) }

      it 'gives them with the half-carry and the carry flags on' do
        expect(described_class.registers_after_boot(header)).to eq(
          Ruby::Gbc::Cpu::Registers.new(
            accumulator: 0x01,
            flags: 0xB0,
            register_b: 0x00,
            register_c: 0x13,
            register_d: 0x00,
            register_e: 0xD8,
            register_h: 0x01,
            register_l: 0x4D,
            stack_pointer: 0xFFFE,
            program_counter: 0x0100
          )
        )
      end
    end
  end

  # Only the Color has two (https://gbdev.io/pandocs/CGB_Registers.html).
  describe '.speed_switch' do
    it('never has a change prepared') { expect(described_class.speed_switch).not_to be_armed }
  end

  # https://gbdev.io/pandocs/VDMA.html
  describe '.video_dma' do
    it('never has a copy to make') { expect(described_class.video_dma).not_to be_requested }
  end
end

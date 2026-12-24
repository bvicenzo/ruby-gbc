# frozen_string_literal: true

RSpec.describe Ruby::Gbc::Dmg do
  # https://gbdev.io/pandocs/Power_Up_Sequence.html#cpu-registers, the column DMG, and its note about H and C.
  describe '.registers_after_boot' do
    let(:header) { Ruby::Gbc::Cartridge::Header.parse(image) }

    context 'when the checksum of the header is $00' do
      let(:image) { RomImage.build(title: 'st') } # these two letters make it so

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

    context 'when the checksum of the header is another' do
      let(:image) { RomImage.build(title: 'TETRIS') }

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
end

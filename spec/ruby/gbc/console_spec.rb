# frozen_string_literal: true

RSpec.describe Ruby::Gbc::Console do
  describe '#cpu' do
    subject(:console) { described_class.new(cartridge:) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(title: 'TETRIS')) }

    it 'starts with the registers that the boot ROM leaves, and takes no interrupts', :aggregate_failures do
      expect(console.cpu.registers).to eq(Ruby::Gbc::Dmg.registers_after_boot(cartridge.header))
      expect(console.cpu).not_to be_interrupts_enabled
    end
  end

  # https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers
  describe '#bus' do
    subject(:console) { described_class.new(cartridge:) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(replaced_bytes: { 0x0150 => 0x31 })) }

    it('reaches the cartridge') { expect(console.bus.read(0x0150)).to eq(0x31) }

    it 'reaches the serial port', :aggregate_failures do
      expect(console.bus.read(0xFF01)).to eq(0x00)
      expect(console.bus.read(0xFF02)).to eq(0x7E)
    end

    it 'reaches the interrupts, where VBlank is already requested', :aggregate_failures do
      expect(console.bus.read(0xFF0F)).to eq(0xE1)
      expect(console.bus.read(0xFFFF)).to eq(0x00)
    end
  end

  describe '#step' do
    subject(:console) { described_class.new(cartridge:) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

    context 'when no device has anything to do' do
      it 'runs one instruction', :aggregate_failures do
        expect { console.step }.to change { console.cpu.registers.program_counter }.by(1)
        expect(console.bus.elapsed_dots).to eq(4)
      end
    end

    context 'when a serial transfer ends during the instruction' do
      before do
        console.bus.write(0xFFFF, 0x08)
        console.bus.write(0xFF02, 0x81)
        console.bus.idle_until(console.bus.elapsed_dots + 4092)
      end

      it 'requests its interrupt' do
        console.step

        expect(console.bus.read(0xFF0F)).to eq(0xE9)
      end
    end
  end

  # A frame has 70 224 dots: https://gbdev.io/pandocs/Rendering.html
  describe '#run_frame' do
    subject(:console) { described_class.new(cartridge:) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(image) }

    context 'when the CPU runs all the time' do
      # JR -2, an instruction of 12 dots that jumps to itself.
      let(:image) { RomImage.build(replaced_bytes: { 0x0100 => 0x18, 0x0101 => 0xFE }) }

      it 'runs for a frame, and to the end of its last instruction' do
        console.run_frame

        expect(console.bus.elapsed_dots).to be_between(70_224, 70_224 + 11)
      end

      it 'does not add up what each frame had in excess' do
        3.times { console.run_frame }

        expect(console.bus.elapsed_dots).to be_between(3 * 70_224, (3 * 70_224) + 11)
      end
    end

    context 'when the CPU halts, and nothing will wake it up' do
      let(:image) { RomImage.build(replaced_bytes: { 0x0100 => 0x76 }) }

      it 'ends all the same, with the CPU at rest', :aggregate_failures do
        console.run_frame

        expect(console.bus.elapsed_dots).to eq(70_224)
        expect(console.cpu).to be_halted
      end
    end

    context 'when an undefined opcode locks the CPU up' do
      let(:image) { RomImage.build(replaced_bytes: { 0x0100 => 0xD3 }) }

      it 'ends all the same' do
        console.run_frame

        expect(console.bus.elapsed_dots).to eq(70_224)
      end
    end

    # LD A, $08; LDH ($FF), A; LD A, $81; LDH ($02), A; HALT; INC B; HALT
    context 'when the CPU halts until the end of a serial transfer' do
      let(:image) do
        RomImage.with_program(
          [[0x3E, 0x08], [0xE0, 0xFF], [0x3E, 0x81], [0xE0, 0x02], [0x76], [0x04], [0x76]],
          length: 7
        )
      end

      it 'wakes up, and runs the instruction after HALT' do
        console.run_frame

        expect(console.cpu.registers.register_b).to eq(1)
      end
    end
  end
end

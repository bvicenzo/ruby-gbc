# frozen_string_literal: true

RSpec.describe Ruby::Gbc::Debug::Stepper do
  describe '#rest' do
    subject(:stepper) { described_class.new(console) }

    let(:console) { Ruby::Gbc::Console.new(cartridge:, model: Ruby::Gbc::Models.choose(cartridge.header)) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(image) }

    context 'when the CPU is not halted' do
      let(:image) { RomImage.build }

      it('lets no time pass') { expect { stepper.rest }.not_to change(console.bus, :elapsed_dots) }
    end

    context 'when the CPU is halted' do
      context 'and no interrupt comes in a second' do
        let(:image) { RomImage.build(replaced_bytes: { 0x0100 => 0x76 }) }

        before { console.step }

        it('waits that long') { expect { stepper.rest }.to change(console.bus, :elapsed_dots).by(4_194_304) }
      end

      # LD A, 8; LDH ($FF), A; LD A, $81; LDH ($02), A; HALT; INC B. It needs 6 steps, with the jump over the header.
      context 'and an interrupt comes' do
        let(:image) do
          RomImage.with_program([[0x3E, 0x08], [0xE0, 0xFF], [0x3E, 0x81], [0xE0, 0x02], [0x76], [0x04]], length: 6)
        end

        before { 6.times { console.step } }

        it 'stops before the next instruction' do
          stepper.rest

          expect(console.cpu.registers).to have_attributes(program_counter: 0x0159, register_b: 0)
        end
      end

      # LD A, 1; LDH ($4D), A; STOP; INC B, on the Color. It needs 4 steps, with the jump over the header.
      context 'and the pause of a change of speed ends' do
        let(:image) do
          RomImage.with_program([[0x3E, 0x01], [0xE0, 0x4D], [0x10, 0x00], [0x04]], length: 4, cgb_flag: 0x80)
        end

        before { 4.times { console.step } }

        it 'stops before the next instruction' do
          stepper.rest

          expect(console.cpu.registers).to have_attributes(program_counter: 0x0156, register_b: 0)
        end
      end
    end
  end

  describe '#ready?' do
    subject(:stepper) { described_class.new(console) }

    let(:console) { Ruby::Gbc::Console.new(cartridge: Ruby::Gbc::Cartridge::Loader.from_bytes(image)) }

    context 'when the CPU runs' do
      let(:image) { RomImage.build }

      it { expect(stepper).to be_ready }
    end

    # The VBlank requested since the boot is enabled here, and does not help.
    context 'when an undefined opcode locked the CPU up' do
      let(:image) { RomImage.build(replaced_bytes: { 0x0100 => 0xD3 }) }

      before do
        console.step
        console.bus.write(0xFFFF, 0x01)
      end

      it { expect(stepper).not_to be_ready }
    end

    context 'when the CPU is halted' do
      context 'and no interrupt is pending' do
        let(:image) { RomImage.build(replaced_bytes: { 0x0100 => 0x76 }) }

        before { console.step }

        it { expect(stepper).not_to be_ready }
      end

      context 'and an interrupt is pending' do
        let(:image) { RomImage.build(replaced_bytes: { 0x0100 => 0x76 }) }

        before do
          console.step
          console.bus.write(0xFFFF, 0x01)
        end

        it { expect(stepper).to be_ready }
      end
    end

    # STOP
    context 'when the console is stopped' do
      let(:image) { RomImage.build(replaced_bytes: { 0x0100 => 0x10 }) }

      before { console.step }

      it 'is true only once a button is held' do
        expect { console.buttons = Ruby::Gbc::Joypad::A }.to change(stepper, :ready?).from(false).to(true)
      end
    end
  end

  describe '#handler_next?' do
    subject(:stepper) { described_class.new(console) }

    let(:console) { Ruby::Gbc::Console.new(cartridge: Ruby::Gbc::Cartridge::Loader.from_bytes(image)) }

    context 'when no interrupt is pending' do
      # EI
      let(:image) { RomImage.with_program([[0xFB], [0x00]], length: 2) }

      before { 3.times { console.step } }

      it { expect(stepper).not_to be_handler_next }
    end

    # The VBlank requested since the boot is enabled here.
    context 'when an interrupt is pending' do
      context 'but the CPU does not take interrupts' do
        let(:image) { RomImage.build }

        before { console.bus.write(0xFFFF, 0x01) }

        it { expect(stepper).not_to be_handler_next }
      end

      context 'and the CPU takes interrupts' do
        # EI
        let(:image) { RomImage.with_program([[0xFB], [0x00]], length: 2) }

        before do
          3.times { console.step }
          console.bus.write(0xFFFF, 0x01)
        end

        it { expect(stepper).to be_handler_next }
      end
    end
  end
end

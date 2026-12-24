# frozen_string_literal: true

# The registers IF, at $FF0F, and IE, at $FFFF, and the order of the sources:
# https://gbdev.io/pandocs/Interrupts.html
RSpec.describe Ruby::Gbc::InterruptController do
  describe '#pending' do
    subject(:interrupts) { described_class.new }

    context 'when nothing was requested' do
      before { interrupts.write(0xFFFF, 0xFF) }

      it { expect(interrupts.pending).to eq(0b0_0000) }
    end

    context 'when an interrupt was requested' do
      before { interrupts.request(described_class::SERIAL) }

      context 'but it is not enabled' do
        before { interrupts.write(0xFFFF, 0b1_0111) }

        it { expect(interrupts.pending).to eq(0b0_0000) }
      end

      context 'and it is enabled' do
        before { interrupts.write(0xFFFF, 0b0_1000) }

        it { expect(interrupts.pending).to eq(0b0_1000) }
      end
    end

    context 'when an interrupt was requested after it was enabled' do
      before do
        interrupts.write(0xFFFF, 0b0_0100)
        interrupts.request(described_class::TIMER)
      end

      it { expect(interrupts.pending).to eq(0b0_0100) }
    end

    # "a manually requested interrupt": https://gbdev.io/pandocs/Interrupts.html#ff0f--if-interrupt-flag
    context 'when the program requested interrupts itself' do
      before do
        interrupts.write(0xFFFF, 0b1_1111)
        interrupts.write(0xFF0F, 0b1_0010)
      end

      it { expect(interrupts.pending).to eq(0b1_0010) }
    end

    # Bits 5 to 7 of IE hold what is written, but there is no such interrupt.
    context 'when bits with no source are on in both registers' do
      before do
        interrupts.write(0xFFFF, 0b1110_0000)
        interrupts.write(0xFF0F, 0b1110_0000)
      end

      it { expect(interrupts.pending).to eq(0b0_0000) }
    end
  end

  describe '#request' do
    subject(:interrupts) { described_class.new(requested: described_class::VBLANK) }

    it 'keeps what was requested before' do
      interrupts.request(described_class::JOYPAD)

      expect(interrupts.read(0xFF0F)).to eq(0b1111_0001)
    end
  end

  describe '#read' do
    # The 3 bits with no source read 1: https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf, 4.7.
    context 'when the register is IF' do
      subject(:interrupts) { described_class.new }

      context 'and nothing was requested' do
        it { expect(interrupts.read(0xFF0F)).to eq(0b1110_0000) }
      end

      context 'and interrupts were requested, but not enabled' do
        before { interrupts.write(0xFF0F, 0b0_1010) }

        it { expect(interrupts.read(0xFF0F)).to eq(0b1110_1010) }
      end

      context 'and a device has an interrupt to request, but did not catch up yet' do
        let(:device) { instance_double(Ruby::Gbc::Serial) }

        before do
          allow(device).to receive(:catch_up) { interrupts.request(described_class::SERIAL) }
          interrupts.attach(device)
        end

        it('already shows it') { expect(interrupts.read(0xFF0F)).to eq(0b1110_1000) }
      end
    end

    # All 8 bits hold what is written: the same document, 4.8.
    context 'when the register is IE' do
      subject(:interrupts) { described_class.new }

      context 'and nothing was written to it' do
        it { expect(interrupts.read(0xFFFF)).to eq(0x00) }
      end

      context 'and a byte was written to it' do
        before { interrupts.write(0xFFFF, 0b1010_0101) }

        it { expect(interrupts.read(0xFFFF)).to eq(0b1010_0101) }
      end
    end
  end

  describe '#write' do
    context 'when the register is IF' do
      subject(:interrupts) { described_class.new(requested: described_class::VBLANK) }

      context 'and the bit of a requested interrupt is off' do
        it 'discards the request' do
          interrupts.write(0xFF0F, 0b0_0010)

          expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
        end
      end

      # "If IF is written the same cycle one of its flags is set to '1', the written value is saved": TCAGBD, 4.7.
      context 'and a device has an interrupt to request, but did not catch up yet' do
        let(:device) { instance_double(Ruby::Gbc::Serial) }

        before do
          allow(device).to receive(:catch_up).and_invoke(-> { interrupts.request(described_class::SERIAL) }, -> {})
          interrupts.attach(device)
        end

        it 'discards that request too' do
          interrupts.write(0xFF0F, 0b0_0000)

          expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
        end
      end
    end

    context 'when the register is IE' do
      subject(:interrupts) { described_class.new(requested: described_class::VBLANK) }

      it 'changes no request' do
        interrupts.write(0xFFFF, 0b0_0000)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0001)
      end
    end
  end

  # The addresses: https://gbdev.io/pandocs/Interrupt_Sources.html
  describe '#acknowledge' do
    subject(:interrupts) { described_class.new }

    context 'when none of the requested interrupts is among the enabled ones' do
      before { interrupts.write(0xFF0F, 0b0_0100) }

      it 'gives $0000, and keeps the requests', :aggregate_failures do
        expect(interrupts.acknowledge(0b1_1011)).to eq(0x0000)
        expect(interrupts.read(0xFF0F)).to eq(0b1110_0100)
      end
    end

    context 'when all of the interrupts are requested and enabled' do
      before { interrupts.write(0xFF0F, 0b1_1111) }

      it 'gives the handler of VBlank, and discards only its request', :aggregate_failures do
        expect(interrupts.acknowledge(0b1_1111)).to eq(0x0040)
        expect(interrupts.read(0xFF0F)).to eq(0b1111_1110)
      end
    end

    context 'when all but VBlank are enabled' do
      before { interrupts.write(0xFF0F, 0b1_1111) }

      it 'gives the handler of STAT, and discards only its request', :aggregate_failures do
        expect(interrupts.acknowledge(0b1_1110)).to eq(0x0048)
        expect(interrupts.read(0xFF0F)).to eq(0b1111_1101)
      end
    end

    context 'when the timer, the serial port and the joypad are enabled' do
      before { interrupts.write(0xFF0F, 0b1_1111) }

      it 'gives the handler of the timer, and discards only its request', :aggregate_failures do
        expect(interrupts.acknowledge(0b1_1100)).to eq(0x0050)
        expect(interrupts.read(0xFF0F)).to eq(0b1111_1011)
      end
    end

    context 'when the serial port and the joypad are enabled' do
      before { interrupts.write(0xFF0F, 0b1_1111) }

      it 'gives the handler of the serial port, and discards only its request', :aggregate_failures do
        expect(interrupts.acknowledge(0b1_1000)).to eq(0x0058)
        expect(interrupts.read(0xFF0F)).to eq(0b1111_0111)
      end
    end

    context 'when only the joypad is enabled' do
      before { interrupts.write(0xFF0F, 0b1_1111) }

      it 'gives the handler of the joypad, and discards only its request', :aggregate_failures do
        expect(interrupts.acknowledge(0b1_0000)).to eq(0x0060)
        expect(interrupts.read(0xFF0F)).to eq(0b1110_1111)
      end
    end

    context 'when a device has an interrupt to request, but did not catch up yet' do
      let(:device) { instance_double(Ruby::Gbc::Serial) }

      before do
        interrupts.write(0xFF0F, 0b1_0000)
        interrupts.attach(device)
        allow(device).to receive(:catch_up) { interrupts.request(described_class::SERIAL) }
      end

      it('counts it') { expect(interrupts.acknowledge(0b1_1111)).to eq(0x0058) }
    end
  end
end

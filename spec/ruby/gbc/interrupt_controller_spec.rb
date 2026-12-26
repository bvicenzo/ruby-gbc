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
        let(:device) { instance_double(Ruby::Gbc::Serial, deadline: Ruby::Gbc::NEVER) }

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
        let(:device) { instance_double(Ruby::Gbc::Serial, deadline: Ruby::Gbc::NEVER) }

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

  # "Bit 0 (VBlank) has the highest priority": https://gbdev.io/pandocs/Interrupts.html#interrupt-priorities
  describe '#highest_priority' do
    subject(:interrupts) { described_class.new }

    context 'when no interrupt is pending' do
      before { interrupts.write(0xFF0F, 0b1_1111) }

      it { expect(interrupts.highest_priority).to eq(0) }
    end

    context 'when one interrupt is pending' do
      before do
        interrupts.write(0xFFFF, 0b1_0000)
        interrupts.write(0xFF0F, 0b1_1111)
      end

      it { expect(interrupts.highest_priority).to eq(described_class::JOYPAD) }
    end

    context 'when several interrupts are pending' do
      before do
        interrupts.write(0xFFFF, 0b1_1010)
        interrupts.write(0xFF0F, 0b1_1111)
      end

      it('is the one of the lowest bit') { expect(interrupts.highest_priority).to eq(described_class::STAT) }
    end

    context 'when a device has an interrupt to request, but did not catch up yet' do
      let(:device) { instance_double(Ruby::Gbc::Serial, deadline: Ruby::Gbc::NEVER) }

      before do
        interrupts.write(0xFFFF, 0b1_1111)
        interrupts.write(0xFF0F, 0b1_0000)
        interrupts.attach(device)
        allow(device).to receive(:catch_up) { interrupts.request(described_class::SERIAL) }
      end

      it('counts it') { expect(interrupts.highest_priority).to eq(described_class::SERIAL) }
    end

    context 'when it is asked many times' do
      it('creates no object') { expect { interrupts.highest_priority }.to allocate_nothing }
    end
  end

  # The addresses: https://gbdev.io/pandocs/Interrupt_Sources.html
  describe '#acknowledge' do
    subject(:interrupts) { described_class.new(requested: 0b1_1111) }

    # https://github.com/Gekkio/mooneye-test-suite/blob/main/acceptance/interrupts/ie_push.s, round 1
    context 'when there is no source' do
      it 'gives $0000, and keeps the requests', :aggregate_failures do
        expect(interrupts.acknowledge(0, 0)).to eq(0x0000)
        expect(interrupts.read(0xFF0F)).to eq(0b1111_1111)
      end
    end

    context 'when the source is VBlank' do
      it 'gives the address of its handler, and discards only its request', :aggregate_failures do
        expect(interrupts.acknowledge(described_class::VBLANK, 0)).to eq(0x0040)
        expect(interrupts.read(0xFF0F)).to eq(0b1111_1110)
      end
    end

    context 'when the source is STAT' do
      it 'gives the address of its handler, and discards only its request', :aggregate_failures do
        expect(interrupts.acknowledge(described_class::STAT, 0)).to eq(0x0048)
        expect(interrupts.read(0xFF0F)).to eq(0b1111_1101)
      end
    end

    context 'when the source is the timer' do
      it 'gives the address of its handler, and discards only its request', :aggregate_failures do
        expect(interrupts.acknowledge(described_class::TIMER, 0)).to eq(0x0050)
        expect(interrupts.read(0xFF0F)).to eq(0b1111_1011)
      end
    end

    context 'when the source is the serial port' do
      it 'gives the address of its handler, and discards only its request', :aggregate_failures do
        expect(interrupts.acknowledge(described_class::SERIAL, 0)).to eq(0x0058)
        expect(interrupts.read(0xFF0F)).to eq(0b1111_0111)
      end
    end

    context 'when the source is the joypad' do
      it 'gives the address of its handler, and discards only its request', :aggregate_failures do
        expect(interrupts.acknowledge(described_class::JOYPAD, 0)).to eq(0x0060)
        expect(interrupts.read(0xFF0F)).to eq(0b1110_1111)
      end
    end

    # Gambatte's ROMs `tima/tc00_irq_late_retrigger` and `ly0/lycint152_lyc0irq_late_retrigger` judge it:
    # https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test
    context 'when a device requests the same interrupt again until that dot' do
      let(:device) { instance_double(Ruby::Gbc::Timer, deadline: Ruby::Gbc::NEVER) }

      before do
        interrupts.write(0xFF0F, 0b0_0100)
        interrupts.attach(device)
        allow(device).to receive(:catch_up)
        allow(device).to receive(:catch_up).with(102) { interrupts.request(described_class::TIMER) }
      end

      it 'discards that request too' do
        interrupts.acknowledge(described_class::TIMER, 102)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
      end
    end

    context 'when the interrupt was pending' do
      before { interrupts.write(0xFFFF, 0b0_0011) }

      it 'is not pending any more' do
        interrupts.acknowledge(described_class::VBLANK, 0)

        expect(interrupts.pending).to eq(0b0_0010)
      end
    end

    context 'when it is called many times' do
      it('creates no object') { expect { interrupts.acknowledge(described_class::TIMER, 0) }.to allocate_nothing }
    end
  end

  describe '#next_deadline' do
    subject(:interrupts) { described_class.new }

    context 'when no device was attached' do
      it('never comes') { expect(interrupts.next_deadline).to eq(Ruby::Gbc::NEVER) }
    end

    context 'when several devices were attached' do
      let(:timer) { instance_double(Ruby::Gbc::Timer, deadline: 300) }
      let(:serial) { instance_double(Ruby::Gbc::Serial, deadline: 200) }

      before do
        interrupts.attach(serial)
        interrupts.attach(timer)
      end

      context 'and none of them moved its deadline' do
        it('is the nearest of theirs') { expect(interrupts.next_deadline).to eq(200) }
      end

      context 'and one of them says that its deadline changed' do
        before do
          allow(serial).to receive(:deadline).and_return(400)
          interrupts.deadline_changed
        end

        it('looks for the nearest again') { expect(interrupts.next_deadline).to eq(300) }
      end
    end
  end

  describe '#detach' do
    subject(:interrupts) { described_class.new }

    let(:timer) { instance_double(Ruby::Gbc::Timer, deadline: 300, catch_up: nil) }
    let(:serial) { instance_double(Ruby::Gbc::Serial, deadline: 200, catch_up: nil) }

    before do
      interrupts.attach(timer)
      interrupts.attach(serial)
      interrupts.detach(serial)
    end

    it('waits for the others alone') { expect(interrupts.next_deadline).to eq(300) }

    it 'no longer lets the device catch up' do
      interrupts.catch_up_devices(250)

      expect(serial).not_to have_received(:catch_up)
    end
  end

  describe '#deadline_changed' do
    subject(:interrupts) { Ruby::Gbc::Console.new(cartridge:).interrupts }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

    context 'when it is called many times' do
      it('creates no object') { expect { interrupts.deadline_changed }.to allocate_nothing }
    end
  end

  describe '#catch_up_devices' do
    subject(:interrupts) { described_class.new }

    let(:timer) { instance_double(Ruby::Gbc::Timer, deadline: 300, catch_up: nil) }
    let(:serial) { instance_double(Ruby::Gbc::Serial, deadline: 200, catch_up: nil) }

    before do
      interrupts.attach(timer)
      interrupts.attach(serial)
    end

    it 'lets every device catch up with the dot', :aggregate_failures do
      interrupts.catch_up_devices(250)

      expect(timer).to have_received(:catch_up).with(250)
      expect(serial).to have_received(:catch_up).with(250)
    end
  end
end

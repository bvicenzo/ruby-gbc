# frozen_string_literal: true

# The registers SB, at $FF01, and SC, at $FF02: https://gbdev.io/pandocs/Serial_Data_Transfer_(Link_Cable).html
#
# The port keeps no time of its own: it looks at the clock of the bus, which these examples move with `idle_until`. One
# bit takes 512 dots, at 8192 Hz, and a byte 4096.
RSpec.describe Ruby::Gbc::Serial do
  describe '#read' do
    subject(:serial) { described_class.new(clock: bus, interrupts: Ruby::Gbc::InterruptController.new) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

    # https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers
    context 'when nothing was written' do
      context 'and the register is SB' do
        it { expect(serial.read(0xFF01)).to eq(0x00) }
      end

      context 'and the register is SC' do
        it('has 1 in the bits with no use') { expect(serial.read(0xFF02)).to eq(0x7E) }
      end
    end

    context 'when a byte waits to be sent' do
      before { serial.write(0xFF01, 0b0101_0011) }

      it { expect(serial.read(0xFF01)).to eq(0b0101_0011) }
    end

    context 'when a transfer runs with the clock of this console' do
      before do
        serial.write(0xFF01, 0b0101_0011)
        serial.write(0xFF02, 0x81)
      end

      context 'and the first bit did not go out yet' do
        before { bus.idle_until(508) }

        it('has the byte in SB') { expect(serial.read(0xFF01)).to eq(0b0101_0011) }
      end

      # A cable with nothing at the other end gives ones.
      context 'and the first bit has just gone out' do
        before { bus.idle_until(512) }

        it('has the other 7 bits in SB, and a 1') { expect(serial.read(0xFF01)).to eq(0b1010_0111) }
      end

      context 'and the last bit did not go out yet' do
        before { bus.idle_until(4092) }

        it 'has the last bit in SB, and says that the transfer goes on', :aggregate_failures do
          expect(serial.read(0xFF01)).to eq(0b1111_1111)
          expect(serial.read(0xFF02)).to eq(0xFF)
        end
      end

      context 'and the last bit has just gone out' do
        before { bus.idle_until(4096) }

        it 'has the byte received in SB, and says that the transfer ended', :aggregate_failures do
          expect(serial.read(0xFF01)).to eq(0xFF)
          expect(serial.read(0xFF02)).to eq(0x7F)
        end
      end
    end

    # Nobody gives the clock, so no bit moves.
    context 'when a transfer waits for the clock of the other console' do
      before do
        serial.write(0xFF01, 0b0101_0011)
        serial.write(0xFF02, 0x80)
        bus.idle_until(1_000_000)
      end

      it 'has the byte in SB, and says that the transfer goes on', :aggregate_failures do
        expect(serial.read(0xFF01)).to eq(0b0101_0011)
        expect(serial.read(0xFF02)).to eq(0xFE)
      end
    end
  end

  describe '#write' do
    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

    context 'when it starts a transfer with the clock of this console, and something is at the other end' do
      subject(:serial) { described_class.new(clock: bus, interrupts: Ruby::Gbc::InterruptController.new, link:) }

      let(:link) { instance_double(described_class::NothingConnected, exchange: 0x3C) }

      before do
        serial.write(0xFF01, 0x42)
        serial.write(0xFF02, 0x81)
      end

      it('hands the byte over') { expect(link).to have_received(:exchange).with(0x42).once }

      it 'receives the byte of the other end' do
        bus.idle_until(4096)

        expect(serial.read(0xFF01)).to eq(0x3C)
      end
    end

    context 'when it stops a transfer' do
      subject(:serial) { described_class.new(clock: bus, interrupts:) }

      let(:interrupts) { Ruby::Gbc::InterruptController.new }

      before do
        serial.write(0xFF01, 0b0101_0011)
        serial.write(0xFF02, 0x81)
        bus.idle_until(512)
        serial.write(0xFF02, 0x01)
        bus.idle_until(10_000)
      end

      it 'leaves in SB the bits that had moved, and requests no interrupt', :aggregate_failures do
        expect(serial.read(0xFF01)).to eq(0b1010_0111)
        expect(interrupts.read(0xFF0F)).to eq(0xE0)
      end
    end
  end

  # When something will happen that the CPU has to know about, in dots of the clock.
  describe '#deadline' do
    subject(:serial) { described_class.new(clock: bus, interrupts: Ruby::Gbc::InterruptController.new) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

    context 'when no transfer runs' do
      it { expect(serial.deadline).to eq(described_class::NEVER) }
    end

    context 'when a transfer waits for the clock of the other console' do
      before { serial.write(0xFF02, 0x80) }

      it { expect(serial.deadline).to eq(described_class::NEVER) }
    end

    context 'when a transfer runs with the clock of this console' do
      before do
        bus.idle_until(1000)
        serial.write(0xFF02, 0x81)
      end

      it('is the end of the transfer') { expect(serial.deadline).to eq(5096) }
    end

    context 'when a transfer has ended' do
      before do
        serial.write(0xFF02, 0x81)
        bus.idle_until(4096)
        serial.catch_up
      end

      it { expect(serial.deadline).to eq(described_class::NEVER) }
    end
  end

  describe '#catch_up' do
    subject(:serial) { described_class.new(clock: bus, interrupts:) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }

    before { serial.write(0xFF02, 0x81) }

    context 'when the transfer did not end yet' do
      before { bus.idle_until(4092) }

      it 'requests no interrupt' do
        serial.catch_up

        expect(interrupts.read(0xFF0F)).to eq(0xE0)
      end
    end

    context 'when the transfer has just ended' do
      before { bus.idle_until(4096) }

      it 'requests the interrupt of the serial port' do
        serial.catch_up

        expect(interrupts.read(0xFF0F)).to eq(0xE8)
      end
    end

    context 'when the program discarded the interrupt after the end of the transfer' do
      before do
        bus.idle_until(4096)
        serial.catch_up
        interrupts.write(0xFF0F, 0x00)
      end

      it 'does not request it again' do
        serial.catch_up

        expect(interrupts.read(0xFF0F)).to eq(0xE0)
      end
    end
  end
end

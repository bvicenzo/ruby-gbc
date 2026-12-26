# frozen_string_literal: true

# The registers SB, at $FF01, and SC, at $FF02: https://gbdev.io/pandocs/Serial_Data_Transfer_(Link_Cable).html
#
# The port keeps no time of its own: it looks at the clock of the bus, which these examples move with `idle_until`. One
# bit takes 512 dots, at 8192 Hz, and a byte 4096.
#
# The clock of the port comes from the bit 7 of the system counter, which goes off every 256 dots: the first time after a
# write to SC does nothing, and the second moves a bit. SameBoy does so (GB_serial_master_edge,
# https://github.com/LIJI32/SameBoy/blob/master/Core/timing.c), and Gambatte's ROMs of the folder `serial` judge it:
# https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test
RSpec.describe Ruby::Gbc::Serial do
  describe '#read' do
    subject(:serial) { described_class.new(clock: bus, system_counter:, interrupts: Ruby::Gbc::InterruptController.new) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock: bus) }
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
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock: bus) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

    context 'when it starts a transfer with the clock of this console, and something is at the other end' do
      subject(:serial) { described_class.new(clock: bus, system_counter:, interrupts:, link:) }

      let(:interrupts) { Ruby::Gbc::InterruptController.new }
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

    # The Color has a clock of 262 144 Hz too, which takes 16 dots for a bit: 128 for a byte. The bit 1 of SC chooses it.
    context 'when it starts a transfer on the Color' do
      subject(:serial) { described_class.new(clock: bus, system_counter:, interrupts:, model: Ruby::Gbc::Cgb) }

      let(:interrupts) { Ruby::Gbc::InterruptController.new }

      context 'and it chooses the clock of the first model' do
        before { serial.write(0xFF02, 0x81) }

        it 'takes as long as there', :aggregate_failures do
          bus.idle_until(4092)
          expect(serial.read(0xFF02)).to eq(0b1111_1101)

          bus.idle_until(4096)
          expect(serial.read(0xFF02)).to eq(0b0111_1101)
        end
      end

      context 'and it chooses the fast clock' do
        before { serial.write(0xFF02, 0x83) }

        it 'takes 128 dots', :aggregate_failures do
          bus.idle_until(124)
          expect(serial.read(0xFF02)).to eq(0b1111_1111)

          bus.idle_until(128)
          expect(serial.read(0xFF02)).to eq(0b0111_1111)
        end
      end
    end

    context 'when it stops a transfer' do
      subject(:serial) { described_class.new(clock: bus, system_counter:, interrupts:) }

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

  # The boot ROM of the Color chose the compatibility mode, where the port has no fast clock
  # (https://gbdev.io/pandocs/Serial_Data_Transfer_(Link_Cable).html).
  describe '#model=' do
    subject(:serial) { described_class.new(clock: bus, system_counter:, interrupts:, model: Ruby::Gbc::Cgb) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: nil) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock: bus) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }

    it 'has the control bits that the other model starts with' do
      expect { serial.model = Ruby::Gbc::Cgb::NonCgbMode }.to change { serial.read(0xFF02) }.from(0x7F).to(0x7E)
    end

    it 'can no longer choose the fast clock' do
      serial.model = Ruby::Gbc::Cgb::NonCgbMode
      serial.write(0xFF02, 0b0000_0011)

      expect(serial.read(0xFF02)).to eq(0b0111_1111)
    end
  end

  # When something will happen that the CPU has to know about, in dots of the clock.
  describe '#deadline' do
    subject(:serial) { described_class.new(clock: bus, system_counter:, interrupts:) }

    let(:interrupts) { Ruby::Gbc::InterruptController.new }
    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock: bus) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

    context 'when no transfer runs' do
      it { expect(serial.deadline).to eq(Ruby::Gbc::NEVER) }
    end

    context 'when a transfer waits for the clock of the other console' do
      before { serial.write(0xFF02, 0x80) }

      it { expect(serial.deadline).to eq(Ruby::Gbc::NEVER) }
    end

    context 'when a transfer started right after the bit of the system counter went off' do
      before do
        bus.idle_until(1024)
        serial.write(0xFF02, 0x81)
      end

      it('is 16 times of 256 dots later') { expect(serial.deadline).to eq(1024 + 4096) }
    end

    context 'when a transfer started right before the bit of the system counter goes off' do
      before do
        bus.idle_until(1020)
        serial.write(0xFF02, 0x81)
      end

      it('already counts that time') { expect(serial.deadline).to eq(1024 + 3840) }
    end

    context 'when a transfer has ended' do
      before do
        serial.write(0xFF02, 0x81)
        bus.idle_until(4096)
        serial.catch_up
      end

      it { expect(serial.deadline).to eq(Ruby::Gbc::NEVER) }
    end

    context 'when the interrupt controller knows the port' do
      before { interrupts.attach(serial) }

      context 'and a transfer starts' do
        before { serial.write(0xFF02, 0x81) }

        it('tells it the deadline') { expect(interrupts.next_deadline).to eq(4096) }
      end

      context 'and the program gives the transfer up' do
        before do
          serial.write(0xFF02, 0x81)
          serial.write(0xFF02, 0x01)
        end

        it('tells it that there is none') { expect(interrupts.next_deadline).to eq(Ruby::Gbc::NEVER) }
      end

      context 'and the transfer ends' do
        before do
          serial.write(0xFF02, 0x81)
          serial.catch_up(4096)
        end

        it('tells it that there is none') { expect(interrupts.next_deadline).to eq(Ruby::Gbc::NEVER) }
      end
    end
  end

  # At double speed a bit takes half of the time: https://gbdev.io/pandocs/Serial_Data_Transfer_(Link_Cable).html.
  describe '#speed_changed' do
    subject(:serial) { described_class.new(clock: bus, system_counter:, interrupts: Ruby::Gbc::InterruptController.new) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock: bus) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

    before { system_counter.attach(serial) }

    context 'when no transfer runs' do
      before { system_counter.change_speed(double: true) { bus.skip(4) } }

      it { expect(serial.deadline).to eq(Ruby::Gbc::NEVER) }
    end

    context 'when a transfer runs' do
      before do
        serial.write(0xFF02, 0x81)
        bus.idle_until(124)
        system_counter.change_speed(double: true) { bus.skip(4) }
      end

      it('moves the bits that are left twice as fast') { expect(serial.deadline).to eq(128 + (4096 / 2)) }
    end
  end

  # A write to DIV. The bit that the port watches is on from the dot 128 to the 255.
  describe '#counter_reset' do
    subject(:serial) { described_class.new(clock: bus, system_counter:, interrupts: Ruby::Gbc::InterruptController.new) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock: bus) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

    before { system_counter.attach(serial) }

    context 'when no transfer runs' do
      before { system_counter.write(0xFF04, 0) }

      it { expect(serial.deadline).to eq(Ruby::Gbc::NEVER) }
    end

    context 'when a transfer runs' do
      before { serial.write(0xFF02, 0x81) }

      context 'and the bit is off' do
        before do
          bus.idle_until(124)
          system_counter.write(0xFF04, 0)
        end

        it('waits for the bit again') { expect(serial.deadline).to eq(124 + 4096) }
      end

      context 'and the bit is on' do
        before do
          bus.idle_until(128)
          system_counter.write(0xFF04, 0)
        end

        it('counts that it went off') { expect(serial.deadline).to eq(128 + 3840) }
      end

      context 'and some bits had moved' do
        before do
          serial.write(0xFF01, 0b0101_0011)
          bus.idle_until(1024)
          system_counter.write(0xFF04, 0)
        end

        it 'keeps them, and waits only for the others', :aggregate_failures do
          expect(serial.read(0xFF01)).to eq(0b0100_1111)
          expect(serial.deadline).to eq(4096)
        end
      end

      context 'and the bit is on before the last time' do
        before do
          bus.idle_until(4096 - 4)
          system_counter.write(0xFF04, 0)
        end

        it('ends the transfer at once') { expect(serial.read(0xFF02)).to eq(0x7F) }
      end
    end
  end

  describe '#catch_up' do
    subject(:serial) { described_class.new(clock: bus, system_counter:, interrupts:) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock: bus) }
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

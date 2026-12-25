# frozen_string_literal: true

# The registers TIMA, at $FF05, TMA, at $FF06, and TAC, at $FF07:
# https://gbdev.io/pandocs/Timer_and_Divider_Registers.html. What happens around an overflow, and at writes to DIV and
# TAC, is in https://gbdev.io/pandocs/Timer_Obscure_Behaviour.html
#
# The timer keeps no time of its own: it looks at the clock of the bus, which these examples move with `idle_until`.
RSpec.describe Ruby::Gbc::Timer do
  describe '#read' do
    subject(:timer) { described_class.new(clock: bus, system_counter:, interrupts:) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock: bus) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }

    # https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers
    context 'when nothing was written' do
      context 'and the register is TIMA' do
        it { expect(timer.read(0xFF05)).to eq(0x00) }
      end

      context 'and the register is TMA' do
        it { expect(timer.read(0xFF06)).to eq(0x00) }
      end

      context 'and the register is TAC' do
        it('has 1 in the bits with no use') { expect(timer.read(0xFF07)).to eq(0xF8) }
      end
    end

    context 'when TMA was written' do
      before { timer.write(0xFF06, 0x23) }

      it { expect(timer.read(0xFF06)).to eq(0x23) }
    end

    context 'when TAC was written' do
      before { timer.write(0xFF07, 0x05) }

      it { expect(timer.read(0xFF07)).to eq(0xFD) }
    end

    context 'when the timer is off' do
      before do
        timer.write(0xFF05, 0x12)
        timer.write(0xFF07, 0b001)
        bus.idle_until(10_000)
      end

      it('stays where it was') { expect(timer.read(0xFF05)).to eq(0x12) }
    end

    context 'when the timer counts every 1024 dots' do
      before { timer.write(0xFF07, 0b100) }

      context 'and the count did not go up yet' do
        before { bus.idle_until(1020) }

        it { expect(timer.read(0xFF05)).to eq(0) }
      end

      context 'and the count has just gone up' do
        before { bus.idle_until(1024) }

        it { expect(timer.read(0xFF05)).to eq(1) }
      end
    end

    context 'when the timer counts every 16 dots' do
      before { timer.write(0xFF07, 0b101) }

      context 'and the count did not go up yet' do
        before { bus.idle_until(12) }

        it { expect(timer.read(0xFF05)).to eq(0) }
      end

      context 'and the count has just gone up' do
        before { bus.idle_until(16) }

        it { expect(timer.read(0xFF05)).to eq(1) }
      end

      context 'and nobody looked at it for a long time' do
        before { bus.idle_until(16 * 200) }

        it { expect(timer.read(0xFF05)).to eq(200) }
      end
    end

    context 'when the timer counts every 64 dots' do
      before { timer.write(0xFF07, 0b110) }

      context 'and the count did not go up yet' do
        before { bus.idle_until(60) }

        it { expect(timer.read(0xFF05)).to eq(0) }
      end

      context 'and the count has just gone up' do
        before { bus.idle_until(64) }

        it { expect(timer.read(0xFF05)).to eq(1) }
      end
    end

    context 'when the timer counts every 256 dots' do
      before { timer.write(0xFF07, 0b111) }

      context 'and the count did not go up yet' do
        before { bus.idle_until(252) }

        it { expect(timer.read(0xFF05)).to eq(0) }
      end

      context 'and the count has just gone up' do
        before { bus.idle_until(256) }

        it { expect(timer.read(0xFF05)).to eq(1) }
      end
    end

    # The timer follows the system counter, which was already running.
    context 'when the timer was turned on between two edges' do
      before do
        bus.idle_until(12)
        timer.write(0xFF07, 0b101)
        bus.idle_until(16)
      end

      it('goes up at the next edge') { expect(timer.read(0xFF05)).to eq(1) }
    end

    # TIMA is $00 in the machine cycle of the overflow, and has the value of TMA in the next.
    context 'when the count overflows' do
      before do
        timer.write(0xFF05, 0xFF)
        timer.write(0xFF06, 0x23)
        timer.write(0xFF07, 0b101)
      end

      context 'and the overflow is in this machine cycle' do
        before { bus.idle_until(16) }

        it { expect(timer.read(0xFF05)).to eq(0x00) }
      end

      context 'and the overflow was in the machine cycle before' do
        before { bus.idle_until(20) }

        it { expect(timer.read(0xFF05)).to eq(0x23) }
      end

      context 'and the count went up again since' do
        before { bus.idle_until(32) }

        it { expect(timer.read(0xFF05)).to eq(0x24) }
      end
    end

    context 'when the count overflowed several times, and nobody looked' do
      before do
        timer.write(0xFF05, 0xFF)
        timer.write(0xFF06, 0xFE)
        timer.write(0xFF07, 0b101)
        bus.idle_until(16 * 6)
      end

      it('goes on from TMA each time') { expect(timer.read(0xFF05)).to eq(0xFF) }
    end
  end

  describe '#write' do
    subject(:timer) { described_class.new(clock: bus, system_counter:, interrupts:) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock: bus) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }

    before { interrupts.attach(timer) }

    context 'when TIMA is written while the timer counts' do
      before do
        timer.write(0xFF07, 0b101)
        bus.idle_until(24)
        timer.write(0xFF05, 0x40)
      end

      it 'goes on from that value, at the same edges', :aggregate_failures do
        expect(timer.read(0xFF05)).to eq(0x40)
        bus.idle_until(32)
        expect(timer.read(0xFF05)).to eq(0x41)
      end
    end

    # The machine cycles A and B of the documentation, at the dots 16 and 20.
    context 'when a register is written in the machine cycle of the overflow' do
      before do
        timer.write(0xFF05, 0xFF)
        timer.write(0xFF06, 0x23)
        timer.write(0xFF07, 0b101)
        bus.idle_until(16)
      end

      context 'and it is TIMA' do
        before do
          timer.write(0xFF05, 0x55)
          bus.idle_until(20)
        end

        it 'keeps the value, and requests no interrupt', :aggregate_failures do
          expect(timer.read(0xFF05)).to eq(0x55)
          expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
        end
      end

      context 'and it is TMA' do
        before do
          timer.write(0xFF06, 0x66)
          bus.idle_until(20)
        end

        it 'takes the new value for TIMA, and requests the interrupt', :aggregate_failures do
          expect(timer.read(0xFF05)).to eq(0x66)
          expect(interrupts.read(0xFF0F)).to eq(0b1110_0100)
        end
      end

      context 'and it is TAC, to turn the timer off' do
        before do
          timer.write(0xFF07, 0)
          bus.idle_until(20)
        end

        it 'still takes the value of TMA, and requests the interrupt', :aggregate_failures do
          expect(timer.read(0xFF05)).to eq(0x23)
          expect(interrupts.read(0xFF0F)).to eq(0b1110_0100)
        end
      end
    end

    context 'when a register is written in the machine cycle after the overflow' do
      before do
        timer.write(0xFF05, 0xFF)
        timer.write(0xFF06, 0x23)
        timer.write(0xFF07, 0b101)
        bus.idle_until(20)
      end

      context 'and it is TIMA' do
        before { timer.write(0xFF05, 0x55) }

        it('ignores the value') { expect(timer.read(0xFF05)).to eq(0x23) }
      end

      # https://github.com/Gekkio/mooneye-test-suite/blob/main/acceptance/timer/tma_write_reloading.s
      context 'and it is TMA' do
        before { timer.write(0xFF06, 0x66) }

        it('puts the value in TIMA too') { expect(timer.read(0xFF05)).to eq(0x66) }
      end
    end

    context 'when a register is written two machine cycles after the overflow' do
      before do
        timer.write(0xFF05, 0xFF)
        timer.write(0xFF06, 0x23)
        timer.write(0xFF07, 0b101)
        bus.idle_until(24)
      end

      context 'and it is TIMA' do
        before { timer.write(0xFF05, 0x55) }

        it('has the value') { expect(timer.read(0xFF05)).to eq(0x55) }
      end

      context 'and it is TMA' do
        before { timer.write(0xFF06, 0x66) }

        it('does not change TIMA') { expect(timer.read(0xFF05)).to eq(0x23) }
      end
    end

    # What the timer counts is each time that a signal goes from 1 to 0: the bit that TAC chose, and only if the timer is
    # on. The bit of the slowest rate is on from the dot 512 to the 1023, and that of the fastest from 8 to 15.
    context 'when TAC turns the timer off' do
      before { timer.write(0xFF07, 0b100) }

      context 'and the chosen bit is off' do
        before do
          bus.idle_until(508)
          timer.write(0xFF07, 0b000)
        end

        it { expect(timer.read(0xFF05)).to eq(0) }
      end

      context 'and the chosen bit is on' do
        before do
          bus.idle_until(512)
          timer.write(0xFF07, 0b000)
        end

        it('counts once') { expect(timer.read(0xFF05)).to eq(1) }
      end
    end

    context 'when TAC turns the timer on, and the chosen bit is on' do
      before do
        bus.idle_until(512)
        timer.write(0xFF07, 0b100)
      end

      it('does not count') { expect(timer.read(0xFF05)).to eq(0) }
    end

    # The dots 512 and 520 have the bit of the fastest rate off and on.
    context 'when TAC chooses another bit' do
      before { timer.write(0xFF07, 0b100) }

      context 'and the old one is off' do
        before do
          bus.idle_until(496)
          timer.write(0xFF07, 0b101)
        end

        it { expect(timer.read(0xFF05)).to eq(0) }
      end

      context 'and the old one is on' do
        context 'and the new one is on too' do
          before do
            bus.idle_until(520)
            timer.write(0xFF07, 0b101)
          end

          it { expect(timer.read(0xFF05)).to eq(0) }
        end

        context 'but the new one is off' do
          before do
            bus.idle_until(512)
            timer.write(0xFF07, 0b101)
          end

          it 'counts once, and goes on at the new rate', :aggregate_failures do
            expect(timer.read(0xFF05)).to eq(1)
            bus.idle_until(528)
            expect(timer.read(0xFF05)).to eq(2)
          end
        end
      end
    end

    context 'when TAC makes the timer count once, and that overflows' do
      before do
        timer.write(0xFF05, 0xFF)
        timer.write(0xFF06, 0x23)
        timer.write(0xFF07, 0b100)
        bus.idle_until(512)
        timer.write(0xFF07, 0b000)
      end

      it 'takes the value of TMA one machine cycle later, and requests the interrupt', :aggregate_failures do
        expect(timer.read(0xFF05)).to eq(0x00)
        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
        bus.idle_until(516)
        expect(timer.read(0xFF05)).to eq(0x23)
        expect(interrupts.read(0xFF0F)).to eq(0b1110_0100)
      end
    end
  end

  # A write to DIV. The bit of the slowest rate is on from the dot 512 to the 1023.
  describe '#counter_reset' do
    subject(:timer) { described_class.new(clock: bus, system_counter:, interrupts:) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock: bus) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }

    before { system_counter.attach(timer) }

    context 'when the timer is off' do
      before do
        bus.idle_until(512)
        system_counter.write(0xFF04, 0)
      end

      it { expect(timer.read(0xFF05)).to eq(0) }
    end

    context 'when the timer is on' do
      before { timer.write(0xFF07, 0b100) }

      context 'and the chosen bit is off' do
        before do
          bus.idle_until(508)
          system_counter.write(0xFF04, 0)
        end

        it 'does not count, and waits for a whole period', :aggregate_failures do
          bus.idle_until(508 + 1020)
          expect(timer.read(0xFF05)).to eq(0)
          bus.idle_until(508 + 1024)
          expect(timer.read(0xFF05)).to eq(1)
        end
      end

      context 'and the chosen bit is on' do
        before do
          bus.idle_until(512)
          system_counter.write(0xFF04, 0)
        end

        it('counts once') { expect(timer.read(0xFF05)).to eq(1) }
      end
    end

    # "Writing to DIV, TAC, or other registers won't prevent the IF flag from being set or TIMA from being reloaded."
    context 'when it is in the machine cycle of an overflow' do
      before do
        timer.write(0xFF05, 0xFF)
        timer.write(0xFF06, 0x23)
        timer.write(0xFF07, 0b101)
        bus.idle_until(16)
        system_counter.write(0xFF04, 0)
      end

      it 'still takes the value of TMA, and goes on from there', :aggregate_failures do
        expect(timer.read(0xFF05)).to eq(0x00)
        bus.idle_until(20)
        expect(timer.read(0xFF05)).to eq(0x23)
        bus.idle_until(32)
        expect(timer.read(0xFF05)).to eq(0x24)
      end
    end

    # STOP keeps the counter at 0, and the reload that was coming comes all the same.
    context 'when the counter is held at 0 in the machine cycle of an overflow' do
      before do
        timer.write(0xFF05, 0xFF)
        timer.write(0xFF06, 0x23)
        timer.write(0xFF07, 0b101)
        bus.idle_until(16)
        system_counter.hold
      end

      it 'takes the value of TMA, and counts from there only once the counter goes on', :aggregate_failures do
        bus.idle_until(100)
        expect(timer.read(0xFF05)).to eq(0x23)
        system_counter.release
        bus.idle_until(112)
        expect(timer.read(0xFF05)).to eq(0x23)
        bus.idle_until(116)
        expect(timer.read(0xFF05)).to eq(0x24)
      end
    end
  end

  # Gambatte's `speedchange_tima*` judge it, 32 ROMs with every rate.
  describe '#speed_changed' do
    subject(:timer) { described_class.new(clock: bus, system_counter:, interrupts:) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock: bus) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }

    before { system_counter.attach(timer) }

    context 'when the timer is off' do
      before do
        bus.idle_until(512)
        system_counter.change_speed(double: true) { bus.skip(4) }
      end

      it { expect(timer.read(0xFF05)).to eq(0) }
    end

    context 'when the timer has the slowest rate' do
      before { timer.write(0xFF07, 0b100) }

      context 'and the chosen bit was off' do
        before do
          bus.idle_until(508)
          system_counter.change_speed(double: true) { bus.skip(4) }
        end

        it 'does not count, and then goes twice as fast', :aggregate_failures do
          bus.idle_until(512 + 508)
          expect(timer.read(0xFF05)).to eq(0)
          bus.idle_until(512 + 512)
          expect(timer.read(0xFF05)).to eq(1)
        end
      end

      context 'and the chosen bit was on' do
        before do
          bus.idle_until(512)
          system_counter.change_speed(double: true) { bus.skip(4) }
        end

        it('counts once') { expect(timer.read(0xFF05)).to eq(1) }
      end
    end

    # The bit of the fastest rate goes on at 8 and off at 16.
    context 'when the timer has another rate' do
      before { timer.write(0xFF07, 0b101) }

      context 'and the chosen bit would be on 4 dots later' do
        before do
          bus.idle_until(4)
          system_counter.change_speed(double: true) { bus.skip(4) }
        end

        it('counts once') { expect(timer.read(0xFF05)).to eq(1) }
      end

      context 'and the chosen bit would be off 4 dots later' do
        before do
          bus.idle_until(16)
          system_counter.change_speed(double: true) { bus.skip(4) }
        end

        it('counts only what it had already counted') { expect(timer.read(0xFF05)).to eq(1) }
      end

      # The bit is on at 12, and goes off in those 4.
      context 'and that makes the count overflow' do
        before do
          timer.write(0xFF05, 0xFF)
          timer.write(0xFF06, 0x23)
          bus.idle_until(12)
          system_counter.change_speed(double: true) { bus.skip(4) }
        end

        it 'takes the value of TMA, and requests the interrupt', :aggregate_failures do
          bus.idle_until(20)

          expect(timer.read(0xFF05)).to eq(0x23)
          expect(interrupts.read(0xFF0F)).to eq(0b1110_0100)
        end
      end
    end

    context 'when it overflows at the normal speed again' do
      before do
        [true, false].each { |double| system_counter.change_speed(double:) { bus.skip(0) } }
        timer.write(0xFF05, 0xFF)
        timer.write(0xFF06, 0x23)
        timer.write(0xFF07, 0b101)
      end

      it 'takes the value of TMA 4 dots later', :aggregate_failures do
        bus.idle_until(16)
        expect(timer.read(0xFF05)).to eq(0x00)
        bus.idle_until(20)
        expect(timer.read(0xFF05)).to eq(0x23)
      end
    end

    # A machine cycle has 2 dots, and the timer goes up every 8.
    context 'when it overflows at double speed' do
      before do
        system_counter.change_speed(double: true) { bus.skip(0) }
        bus.speed_changed(double: true)
        timer.write(0xFF05, 0xFF)
        timer.write(0xFF06, 0x23)
        timer.write(0xFF07, 0b101)
      end

      it 'takes the value of TMA 2 dots later', :aggregate_failures do
        bus.idle_until(8)
        expect(timer.read(0xFF05)).to eq(0x00)
        bus.idle_until(10)
        expect(timer.read(0xFF05)).to eq(0x23)
        expect(timer.deadline).to eq(10 + ((0x100 - 0x23) * 8))
      end
    end
  end

  describe '#catch_up' do
    subject(:timer) { described_class.new(clock: bus, system_counter:, interrupts:) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock: bus) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }

    before do
      timer.write(0xFF05, 0xFF)
      timer.write(0xFF07, 0b101)
    end

    context 'when the count overflows in this machine cycle' do
      before { bus.idle_until(16) }

      it 'requests no interrupt yet' do
        timer.catch_up

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
      end
    end

    context 'when the count overflowed in the machine cycle before' do
      before { bus.idle_until(20) }

      it 'requests the interrupt of the timer' do
        timer.catch_up

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0100)
      end
    end

    context 'when it is asked to go further than the present' do
      it 'requests what comes until then', :aggregate_failures do
        timer.catch_up(16)
        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
        timer.catch_up(20)
        expect(interrupts.read(0xFF0F)).to eq(0b1110_0100)
      end
    end

    context 'when it is called many times' do
      it 'creates no object' do
        expect do
          bus.idle
          timer.catch_up
        end.to allocate_nothing
      end
    end
  end

  describe '#deadline' do
    subject(:timer) { described_class.new(clock: bus, system_counter:, interrupts:) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock: bus) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }

    context 'when the timer is off' do
      it('never comes') { expect(timer.deadline).to eq(Ruby::Gbc::NEVER) }
    end

    context 'when the timer is on' do
      before do
        timer.write(0xFF05, 0xFE)
        timer.write(0xFF06, 0xFF)
        timer.write(0xFF07, 0b101)
      end

      context 'and the count did not overflow yet' do
        it('is one machine cycle after it will') { expect(timer.deadline).to eq(36) }
      end

      context 'and the count overflowed' do
        before do
          bus.idle_until(36)
          timer.catch_up
        end

        it('is one machine cycle after the next overflow') { expect(timer.deadline).to eq(52) }
      end
    end

    context 'when the interrupt controller knows the timer' do
      before { interrupts.attach(timer) }

      context 'and the timer starts' do
        before { timer.write(0xFF07, 0b101) }

        it('tells it the deadline') { expect(interrupts.next_deadline).to eq(4100) }
      end

      context 'and the count of a running timer is written' do
        before do
          timer.write(0xFF07, 0b101)
          timer.write(0xFF05, 0xFF)
        end

        it('tells it the new deadline') { expect(interrupts.next_deadline).to eq(20) }
      end

      context 'and the timer stops' do
        before do
          timer.write(0xFF07, 0b101)
          timer.write(0xFF07, 0b000)
        end

        it('tells it that there is none') { expect(interrupts.next_deadline).to eq(Ruby::Gbc::NEVER) }
      end

      context 'and the count has overflowed and started again' do
        before do
          timer.write(0xFF06, 0xFE)
          timer.write(0xFF05, 0xFF)
          timer.write(0xFF07, 0b101)
          timer.catch_up(20)
        end

        it('tells it the deadline of the next overflow') { expect(interrupts.next_deadline).to eq(52) }
      end

      # The bit that the rate watches is on at dot 8, so the reset counts one, and the count overflows.
      context 'and a reset of the system counter makes the count overflow' do
        before do
          timer.write(0xFF05, 0xFF)
          timer.write(0xFF07, 0b101)
          bus.idle_until(8)
          system_counter.attach(timer)
          system_counter.write(0xFF04, 0)
        end

        it('tells it when the interrupt comes') { expect(interrupts.next_deadline).to eq(12) }
      end
    end
  end
end

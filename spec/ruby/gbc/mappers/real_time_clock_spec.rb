# frozen_string_literal: true

# https://gbdev.io/pandocs/MBC3.html#clock-counter-registers. What is not there is in the tests of rtc3test:
# https://github.com/aaaaaa123456789/rtc3test/blob/master/tests.md
RSpec.describe Ruby::Gbc::Mappers::RealTimeClock do
  describe '#follow' do
    subject(:clock) { described_class.new }

    let(:console_clock) { instance_double(Ruby::Gbc::Bus) }

    context 'when the console has run for some time' do
      before { allow(console_clock).to receive(:elapsed_dots).and_return(9 * 4_194_304, 10 * 4_194_304) }

      it 'counts from then on' do
        clock.follow(console_clock)

        expect(clock.registers).to eq([1, 0, 0, 0, 0])
      end
    end
  end

  describe '#console_seconds' do
    subject(:clock) { described_class.new.tap { |new_clock| new_clock.follow(console_clock) } }

    let(:console_clock) { instance_double(Ruby::Gbc::Bus) }

    context 'when a second has not passed' do
      before { allow(console_clock).to receive(:elapsed_dots).and_return(4_194_303) }

      it('has none') { expect(clock.console_seconds).to eq(0) }
    end

    context 'when a second has passed, and the game had stopped the clock' do
      before do
        allow(console_clock).to receive(:elapsed_dots).and_return(4_194_304)
        clock.write(described_class::CONTROL, 0x40)
      end

      it('counts it all the same') { expect(clock.console_seconds).to eq(1) }
    end
  end

  describe '#times_set' do
    subject(:clock) { described_class.new.tap { |new_clock| new_clock.follow(console_clock) } }

    let(:console_clock) { instance_double(Ruby::Gbc::Bus) }

    before { allow(console_clock).to receive(:elapsed_dots).and_return(0, 90 * 4_194_304) }

    context 'when only time passes' do
      it 'does not change' do
        clock.registers

        expect(clock.times_set).to eq(0)
      end
    end

    context 'when the game writes to it' do
      it 'grows, even if the value is the same' do
        2.times { clock.write(1, 30) }

        expect(clock.times_set).to eq(2)
      end
    end
  end

  describe '#pass' do
    subject(:clock) { described_class.new.tap { |new_clock| new_clock.follow(console_clock) } }

    let(:console_clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }

    before { clock.restore(registers:, latched: [0, 0, 0, 0, 0]) }

    context 'when the game stopped the clock' do
      let(:registers) { [59, 59, 23, 0, 0x40] }

      it 'stays as it is' do
        clock.pass(1000)

        expect(clock.registers).to eq([59, 59, 23, 0, 0x40])
      end
    end

    context 'when the clock is going' do
      context 'and no time passes' do
        let(:registers) { [59, 59, 23, 255, 0] }

        it 'stays as it is' do
          clock.pass(0)

          expect(clock.registers).to eq([59, 59, 23, 255, 0])
        end
      end

      context 'and it does not reach the next minute' do
        let(:registers) { [58, 0, 0, 0, 0] }

        it 'counts the seconds' do
          clock.pass(1)

          expect(clock.registers).to eq([59, 0, 0, 0, 0])
        end
      end

      context 'and it reaches the next minute' do
        let(:registers) { [59, 58, 0, 0, 0] }

        it 'starts the seconds again, and counts a minute' do
          clock.pass(1)

          expect(clock.registers).to eq([0, 59, 0, 0, 0])
        end
      end

      context 'and it reaches the next hour' do
        let(:registers) { [59, 59, 22, 0, 0] }

        it 'counts an hour' do
          clock.pass(1)

          expect(clock.registers).to eq([0, 0, 23, 0, 0])
        end
      end

      context 'and it reaches the day 256' do
        let(:registers) { [59, 59, 23, 255, 0] }

        it 'has the ninth bit of the day in the last register' do
          clock.pass(1)

          expect(clock.registers).to eq([0, 0, 0, 0, 0x01])
        end
      end

      context 'and it goes past the day 511' do
        let(:registers) { [59, 59, 23, 255, 0x01] }

        it 'starts the days again, and says that it did' do
          clock.pass(1)

          expect(clock.registers).to eq([0, 0, 0, 0, 0x80])
        end
      end

      context 'and it already said that the days started again' do
        let(:registers) { [0, 0, 0, 7, 0x80] }

        it 'says so until the game takes it away' do
          clock.pass(86_400)

          expect(clock.registers).to eq([0, 0, 0, 8, 0x80])
        end
      end

      context 'and many days pass at once' do
        let(:registers) { [50, 30, 20, 10, 0] }

        it 'counts them all' do
          clock.pass((300 * 86_400) + (4 * 3600) + (31 * 60) + 15)

          expect(clock.registers).to eq([5, 2, 1, 55, 0x01])
        end
      end

      context 'and a register has a value that no clock shows' do
        context 'and it does not reach the end of its bits' do
          let(:registers) { [60, 63, 28, 0, 0] }

          it 'counts from it' do
            clock.pass(1)

            expect(clock.registers).to eq([61, 63, 28, 0, 0])
          end
        end

        context 'and the seconds reach the end of their bits' do
          let(:registers) { [63, 5, 0, 0, 0] }

          it 'starts them again, and counts no minute' do
            clock.pass(1)

            expect(clock.registers).to eq([0, 5, 0, 0, 0])
          end
        end

        context 'and the minutes reach the end of their bits' do
          let(:registers) { [59, 63, 5, 0, 0] }

          it 'starts them again, and counts no hour' do
            clock.pass(1)

            expect(clock.registers).to eq([0, 0, 5, 0, 0])
          end
        end

        context 'and the hours reach the end of their bits' do
          let(:registers) { [59, 59, 31, 5, 0] }

          it 'starts them again, and counts no day' do
            clock.pass(1)

            expect(clock.registers).to eq([0, 0, 0, 5, 0])
          end
        end

        context 'and it goes past the end of its bits and reaches the next minute' do
          let(:registers) { [62, 5, 0, 0, 0] }

          it 'counts only the minutes after it was right again' do
            clock.pass(63)

            expect(clock.registers).to eq([1, 6, 0, 0, 0])
          end
        end
      end
    end
  end

  describe '#read' do
    subject(:clock) { described_class.new.tap { |new_clock| new_clock.follow(console_clock) } }

    let(:console_clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }

    context 'when nothing was latched' do
      before { allow(console_clock).to receive(:elapsed_dots).and_return(0, 4_194_304) }

      it('has the copy, and not the time') { expect(clock.read(0)).to eq(0) }
    end

    context 'when the time was latched' do
      it 'has the time of that moment, however much passes', :aggregate_failures do
        allow(console_clock).to receive(:elapsed_dots).and_return(0, 5 * 4_194_304, 90 * 4_194_304)
        clock.latch(0)
        clock.latch(1)

        expect(clock.read(0)).to eq(5)
        expect(clock.registers.first(2)).to eq([30, 1])
      end
    end
  end

  describe '#latch' do
    subject(:clock) { described_class.new.tap { |new_clock| new_clock.follow(console_clock) } }

    let(:console_clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }

    before { clock.restore(registers: [1, 2, 3, 4, 1], latched: [9, 9, 9, 9, 0]) }

    context 'when 1 is written with no 0 before' do
      before { clock.latch(1) }

      it('keeps the old copy') { expect(clock.latched).to eq([9, 9, 9, 9, 0]) }
    end

    context 'when 0 is written, and nothing else' do
      before { clock.latch(0) }

      it('keeps the old copy') { expect(clock.latched).to eq([9, 9, 9, 9, 0]) }
    end

    context 'when 0 is written, and then something that is not 1' do
      before do
        clock.latch(0)
        clock.latch(2)
      end

      it 'keeps the old copy, even if 1 comes after' do
        clock.latch(1)

        expect(clock.latched).to eq([9, 9, 9, 9, 0])
      end
    end

    context 'when 0 is written, and then 1' do
      before do
        clock.latch(0)
        clock.latch(1)
      end

      it('copies all the registers') { expect(clock.latched).to eq([1, 2, 3, 4, 1]) }

      it 'keeps the copy when 1 is written again' do
        clock.write(0, 30)
        clock.latch(1)

        expect(clock.latched).to eq([1, 2, 3, 4, 1])
      end
    end
  end

  describe '#write' do
    subject(:clock) { described_class.new.tap { |new_clock| new_clock.follow(console_clock) } }

    let(:console_clock) { instance_double(Ruby::Gbc::Bus) }

    context 'when the value has bits that the register does not have' do
      before { allow(console_clock).to receive(:elapsed_dots).and_return(0) }

      it 'keeps only the others' do
        5.times { |register| clock.write(register, 0xFF) }

        expect(clock.registers).to eq([0x3F, 0x3F, 0x1F, 0xFF, 0xC1])
      end
    end

    context 'when the register was latched' do
      before do
        allow(console_clock).to receive(:elapsed_dots).and_return(0)
        clock.restore(registers: [0, 20, 0, 0, 0], latched: [0, 20, 0, 0, 0])
      end

      it 'changes the clock, and not the copy', :aggregate_failures do
        clock.write(1, 30)

        expect(clock.registers[1]).to eq(30)
        expect(clock.read(1)).to eq(20)
      end
    end

    context 'when part of a second had passed' do
      context 'and the seconds are written' do
        before { allow(console_clock).to receive(:elapsed_dots).and_return(0, 4_194_303, 8_388_606, 8_388_607) }

        it 'starts the second again', :aggregate_failures do
          clock.write(0, 10)

          expect(clock.registers[0]).to eq(10)
          expect(clock.registers[0]).to eq(11)
        end
      end

      context 'and another register is written' do
        before { allow(console_clock).to receive(:elapsed_dots).and_return(0, 4_194_303, 4_194_304) }

        it 'does not change when the next second comes' do
          clock.write(1, 10)

          expect(clock.registers.first(2)).to eq([1, 10])
        end
      end

      context 'and the clock is stopped for a while' do
        before do
          allow(console_clock)
            .to receive(:elapsed_dots)
            .and_return(0, 3_000_000, 50_000_000, 51_194_303, 51_194_304)
        end

        it 'goes on from the same part of the second', :aggregate_failures do
          clock.write(4, 0x40)
          clock.write(4, 0x00)

          expect(clock.registers[0]).to eq(0)
          expect(clock.registers[0]).to eq(1)
        end
      end
    end
  end

  describe '#restore' do
    subject(:clock) { described_class.new.tap { |new_clock| new_clock.follow(console_clock) } }

    let(:console_clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }

    context 'when the numbers have bits that the registers do not have' do
      before { clock.restore(registers: Array.new(5, 0xFFFF_FFFF), latched: Array.new(5, 0xFFFF_FFFF)) }

      it 'keeps only the others', :aggregate_failures do
        expect(clock.registers).to eq([0x3F, 0x3F, 0x1F, 0xFF, 0xC1])
        expect(clock.latched).to eq([0x3F, 0x3F, 0x1F, 0xFF, 0xC1])
      end
    end
  end
end

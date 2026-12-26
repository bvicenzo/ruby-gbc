# frozen_string_literal: true

require 'ruby/gbc/saves'

# The form of the file: https://bgb.bircd.org/rtcsave.html
RSpec.describe Ruby::Gbc::Saves::ClockRecord do
  describe '#load' do
    subject(:record) { described_class.new(clock:, time: Ruby::Gbc::Saves::TimeOfDay) }

    let(:clock) { Ruby::Gbc::Mappers::RealTimeClock.new.tap { |new_clock| new_clock.follow(console_clock) } }
    let(:console_clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }

    before { allow(Time).to receive(:now).and_return(Time.at(1_800_000_600)) }

    context 'when the save has the RAM alone' do
      before { record.load([]) }

      it 'starts from 0, and now', :aggregate_failures do
        expect(clock.registers).to eq([0, 0, 0, 0, 0])
        expect(record).to be_starts_now
      end
    end

    context 'when the save has the older form, whose time has 32 bits' do
      before { record.load([1, 2, 3, 4, 0, 5, 6, 7, 8, 1, 1_800_000_000].pack('L<11').bytes) }

      it 'has the time of the save and what passed since, and its copy as it was', :aggregate_failures do
        expect(clock.registers).to eq([1, 12, 3, 4, 0])
        expect(clock.latched).to eq([5, 6, 7, 8, 1])
      end
    end

    context 'when the save has the form of today, whose time has 64 bits' do
      context 'and it is of ten minutes ago' do
        before { record.load([1, 2, 3, 4, 0, 5, 6, 7, 8, 1, 1_800_000_000].pack('L<10 Q<').bytes) }

        it 'has the time of the save and ten minutes more, and its copy as it was', :aggregate_failures do
          expect(clock.registers).to eq([1, 12, 3, 4, 0])
          expect(clock.latched).to eq([5, 6, 7, 8, 1])
          expect(record).not_to be_starts_now
        end
      end

      context 'and it is of the future' do
        before { record.load([1, 2, 3, 4, 0, 5, 6, 7, 8, 1, 1_800_000_601].pack('L<10 Q<').bytes) }

        it('has the time of the save') { expect(clock.registers).to eq([1, 2, 3, 4, 0]) }
      end

      context 'and the game had stopped the clock' do
        before { record.load([1, 2, 3, 4, 0x40, 5, 6, 7, 8, 1, 1_800_000_000].pack('L<10 Q<').bytes) }

        it('has the time of the save') { expect(clock.registers).to eq([1, 2, 3, 4, 0x40]) }
      end
    end
  end

  # A frame of the game has less than a second, so what is missing is that somebody paused the window, that the computer
  # slept, or that it was slow for long.
  describe '#catch_up' do
    subject(:record) { described_class.new(clock:, time:) }

    let(:clock) { Ruby::Gbc::Mappers::RealTimeClock.new.tap { |new_clock| new_clock.follow(console_clock) } }
    let(:console_clock) { instance_double(Ruby::Gbc::Bus) }

    context 'when the run does not look at the time' do
      let(:time) { Ruby::Gbc::Saves::NoTimeOfDay }

      before { allow(console_clock).to receive(:elapsed_dots).and_return(0) }

      it 'leaves the clock as it is' do
        record.catch_up

        expect(clock.registers).to eq([0, 0, 0, 0, 0])
      end
    end

    context 'when the computer counts the time too' do
      let(:time) { Ruby::Gbc::Saves::TimeOfDay }

      # The seconds of the computer and those of the game do not start together, so one may only be the rounding.
      context 'and the game is a second behind it' do
        before do
          allow(Time).to receive(:now).and_return(Time.at(1_800_000_000), Time.at(1_800_000_011))
          allow(console_clock).to receive(:elapsed_dots).and_return(0, 10 * 4_194_304)
        end

        it 'leaves the clock with the time of the game' do
          record.catch_up

          expect(clock.registers).to eq([10, 0, 0, 0, 0])
        end
      end

      context 'and the game is two seconds behind it' do
        before do
          allow(Time).to receive(:now).and_return(Time.at(1_800_000_000), Time.at(1_800_000_012))
          allow(console_clock).to receive(:elapsed_dots).and_return(0, 10 * 4_194_304)
        end

        it 'gives the clock what is missing' do
          record.catch_up

          expect(clock.registers).to eq([12, 0, 0, 0, 0])
        end
      end

      context 'and it already gave the clock what was missing' do
        before do
          allow(Time).to receive(:now).and_return(Time.at(1_800_000_000), Time.at(1_800_003_600))
          allow(console_clock).to receive(:elapsed_dots).and_return(0)
        end

        it 'does not give it again' do
          2.times { record.catch_up }

          expect(clock.registers).to eq([0, 0, 1, 0, 0])
        end
      end

      context 'and the save was loaded after the console was built' do
        before do
          allow(Time).to receive(:now).and_return(Time.at(1_800_000_000), Time.at(1_800_000_600))
          allow(console_clock).to receive(:elapsed_dots).and_return(0)
          record.load([1, 2, 3, 4, 0, 5, 6, 7, 8, 1, 1_800_000_000].pack('L<10 Q<').bytes)
        end

        it 'does not count twice what passed until then' do
          record.catch_up

          expect(clock.registers).to eq([1, 12, 3, 4, 0])
        end
      end

      context 'and the game stopped its clock' do
        before do
          allow(Time).to receive(:now).and_return(Time.at(1_800_000_000), Time.at(1_800_003_600))
          allow(console_clock).to receive(:elapsed_dots).and_return(0)
          clock.write(Ruby::Gbc::Mappers::RealTimeClock::CONTROL, 0x40)
        end

        it 'never gives it that time, not even when the clock goes on', :aggregate_failures do
          record.catch_up
          expect(clock.registers).to eq([0, 0, 0, 0, 0x40])
          clock.write(Ruby::Gbc::Mappers::RealTimeClock::CONTROL, 0)
          record.catch_up
          expect(clock.registers).to eq([0, 0, 0, 0, 0])
        end
      end
    end
  end

  # The clock of the state is another object, which showed 1 hour when the state was saved.
  describe '#went_back' do
    subject(:record) { described_class.new(clock: nil, time: Ruby::Gbc::Saves::TimeOfDay) }

    let(:clock) { Ruby::Gbc::Mappers::RealTimeClock.new.tap { |new_clock| new_clock.follow(console_clock) } }
    let(:console_clock) { instance_double(Ruby::Gbc::Bus) }

    before do
      allow(console_clock).to receive(:elapsed_dots).and_return(500 * 4_194_304)
      clock.restore(registers: [0, 0, 1, 0, 0], latched: [0] * 5)
      allow(Time).to receive(:now).and_return(Time.at(1_800_000_600))
      record.went_back(clock, 1_800_000_000)
    end

    it 'gives the clock what passed since the state was saved' do
      expect(clock.registers).to eq([0, 10, 1, 0, 0])
    end

    it 'counts the time that is played from there on, and not what the state had played', :aggregate_failures do
      allow(Time).to receive(:now).and_return(Time.at(1_800_000_660))
      allow(console_clock).to receive(:elapsed_dots).and_return(530 * 4_194_304)
      record.catch_up

      expect(clock.registers).to eq([0, 11, 1, 0, 0])
      expect(record.times_set).to eq(0)
    end
  end

  describe '#times_set' do
    subject(:record) { described_class.new(clock:, time: Ruby::Gbc::Saves::TimeOfDay) }

    let(:clock) { instance_double(Ruby::Gbc::Mappers::RealTimeClock, times_set: 3) }

    it('is that of the clock') { expect(record.times_set).to eq(3) }
  end

  describe '#must_be_written_at_end?' do
    subject(:record) { described_class.new(clock: Ruby::Gbc::Mappers::RealTimeClock.new, time:) }

    context 'when the computer counts the time too' do
      let(:time) { Ruby::Gbc::Saves::TimeOfDay }

      it { is_expected.not_to be_must_be_written_at_end }
    end

    context 'when the run does not look at the time' do
      let(:time) { Ruby::Gbc::Saves::NoTimeOfDay }

      it { is_expected.to be_must_be_written_at_end }
    end
  end

  describe '#bytes' do
    subject(:record) { described_class.new(clock:, time: Ruby::Gbc::Saves::TimeOfDay) }

    let(:clock) { Ruby::Gbc::Mappers::RealTimeClock.new.tap { |new_clock| new_clock.follow(console_clock) } }
    let(:console_clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }

    before do
      clock.restore(registers: [1, 2, 3, 4, 0x80], latched: [5, 6, 7, 8, 1])
      allow(Time).to receive(:now).and_return(Time.at(0x1_0000_0002))
    end

    it 'has the time, its copy and when it was, in 48 bytes, the lowest byte of each number first' do
      expect(record.bytes.each_slice(4).to_a).to eq(
        [
          [1, 0, 0, 0],
          [2, 0, 0, 0],
          [3, 0, 0, 0],
          [4, 0, 0, 0],
          [0x80, 0, 0, 0],
          [5, 0, 0, 0],
          [6, 0, 0, 0],
          [7, 0, 0, 0],
          [8, 0, 0, 0],
          [1, 0, 0, 0],
          [2, 0, 0, 0],
          [1, 0, 0, 0]
        ]
      )
    end
  end
end

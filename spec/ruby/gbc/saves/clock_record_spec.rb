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

      it('starts from 0') { expect(clock.registers).to eq([0, 0, 0, 0, 0]) }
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

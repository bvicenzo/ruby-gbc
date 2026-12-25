# frozen_string_literal: true

# The facts are in https://gbdev.io/pandocs/Audio.html#length-timer and
# https://gbdev.io/pandocs/Audio_details.html#obscure-behavior; Blargg's `02-len ctr` and `03-trigger` judge them too.
RSpec.describe Ruby::Gbc::Apu::LengthCounter do
  describe '#tick' do
    subject(:counter) { described_class.new(64) }

    context 'when it is not turned on' do
      before { counter.load(63) }

      it('never ends the note') { expect(Array.new(3) { counter.tick }).to eq([false, false, false]) }
    end

    context 'when it is turned on' do
      before { counter.control(enabled: true, triggered: false, between_ticks: false) }

      context 'but the count is already 0' do
        it('does not end the note again') { expect(counter.tick).to be(false) }
      end

      context 'and the count is not 0' do
        before { counter.load(62) }

        it('ends the note when it gets to 0, and only then') do
          expect(Array.new(3) { counter.tick }).to eq([false, true, false])
        end
      end
    end
  end

  describe '#load' do
    subject(:counter) { described_class.new(64) }

    before { counter.control(enabled: true, triggered: false, between_ticks: false) }

    context 'when the number is 0' do
      before { counter.load(0) }

      it('counts the longest note') { expect(Array.new(64) { counter.tick }.index(true)).to eq(63) }
    end

    # The duty of the pulse channels is in the same register.
    context 'when the number has more bits than the counter takes' do
      before { counter.load(0b1111_1111) }

      it('ignores them') { expect(counter.tick).to be(true) }
    end
  end

  describe '#control' do
    subject(:counter) { described_class.new(64) }

    context 'when there is no new note' do
      context 'and it is turned on just before a tick' do
        before { counter.load(63) }

        it 'does not count' do
          expect(counter.control(enabled: true, triggered: false, between_ticks: false)).to be(false)
        end
      end

      context 'and it is turned on between two ticks' do
        context 'but the count is 0' do
          it 'ends nothing' do
            expect(counter.control(enabled: true, triggered: false, between_ticks: true)).to be(false)
          end
        end

        context 'but it was already on' do
          before do
            counter.control(enabled: true, triggered: false, between_ticks: false)
            counter.load(63)
          end

          it('does not count') do
            expect(counter.control(enabled: true, triggered: false, between_ticks: true)).to be(false)
          end
        end

        context 'and the count is 1' do
          before { counter.load(63) }

          it 'counts at once, which ends the note' do
            expect(counter.control(enabled: true, triggered: false, between_ticks: true)).to be(true)
          end
        end
      end
    end

    context 'when there is a new note' do
      context 'and the count is not 0' do
        before do
          counter.load(62)
          counter.control(enabled: true, triggered: true, between_ticks: false)
        end

        it('goes on from it') { expect(Array.new(2) { counter.tick }).to eq([false, true]) }
      end

      context 'and the count is 0 just before a tick' do
        before { counter.control(enabled: true, triggered: true, between_ticks: false) }

        it('starts from the longest') { expect(Array.new(64) { counter.tick }.index(true)).to eq(63) }
      end

      context 'and the count is 0 between two ticks' do
        before { counter.control(enabled: true, triggered: true, between_ticks: true) }

        it('starts from one less') { expect(Array.new(64) { counter.tick }.index(true)).to eq(62) }
      end

      context 'and the count is 0 between two ticks, but it is not turned on' do
        before do
          counter.control(enabled: false, triggered: true, between_ticks: true)
          counter.control(enabled: true, triggered: false, between_ticks: false)
        end

        it('starts from the longest') { expect(Array.new(64) { counter.tick }.index(true)).to eq(63) }
      end

      context 'and turning it on takes the count to 0' do
        before { counter.load(63) }

        it 'does not end the note, and starts from one less', :aggregate_failures do
          expect(counter.control(enabled: true, triggered: true, between_ticks: true)).to be(false)
          expect(Array.new(64) { counter.tick }.index(true)).to eq(62)
        end
      end
    end
  end

  describe '#turn_off' do
    subject(:counter) { described_class.new(64) }

    before do
      counter.load(62)
      counter.control(enabled: true, triggered: false, between_ticks: false)
      counter.turn_off
    end

    it 'stops the count, and keeps it', :aggregate_failures do
      expect(Array.new(2) { counter.tick }).to eq([false, false])
      counter.control(enabled: true, triggered: false, between_ticks: false)
      expect(Array.new(2) { counter.tick }).to eq([false, true])
    end
  end

  describe '#empty' do
    subject(:counter) { described_class.new(64) }

    before do
      counter.load(63)
      counter.empty
    end

    it 'leaves nothing to count, so the next note is the longest' do
      counter.control(enabled: true, triggered: true, between_ticks: false)

      expect(Array.new(64) { counter.tick }.index(true)).to eq(63)
    end
  end
end

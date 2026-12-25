# frozen_string_literal: true

# The facts are in https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, GB_IO_NR42, GB_IO_NR43 and
# prepare_noise_start, for revision E, and SameSuite's `channel_4_*` judge them.
#
# With a shift of 0 the watched bit goes on at every second count, and the first is the first after a note starts.
RSpec.describe Ruby::Gbc::Cgb::Sound::NoiseCounter do
  describe '#start' do
    subject(:counter) { described_class.new(sequencer:) }

    let(:sequencer) { instance_double(Ruby::Gbc::Apu::Sequencer) }

    before { allow(sequencer).to receive(:dots_on) { |dot| dot } }

    context 'when the divider is 2 or more' do
      before { counter.change_period(divider: 2, shift: 0, dot: 0) }

      context 'and the note starts with a block' do
        it 'counts in the middle of the block that comes after 2' do
          counter.run(800)
          counter.start(800, playing: false, converter_on: true)

          expect(counter.next_step_dot).to eq(820)
        end

        it 'waits for a block more with no power in the converter' do
          counter.run(800)
          counter.start(800, playing: false, converter_on: false)

          expect(counter.next_step_dot).to eq(828)
        end
      end

      context 'and the note starts later in a block' do
        it 'counts in the middle of a block all the same' do
          counter.run(806)
          counter.start(806, playing: false, converter_on: true)

          expect(counter.next_step_dot).to eq(828)
        end
      end

      # The count at 820 is the first, and the next would be at 836. With one more, the bit goes off at the first of the
      # new note, and on at the second.
      context 'and a count was 2 dots away' do
        before do
          counter.run(800)
          counter.start(800, playing: false, converter_on: true)
          counter.run(818)
        end

        it 'counts it' do
          counter.start(818, playing: true, converter_on: true)

          expect(counter.next_step_dot).to eq(818 + 26 + 16)
        end
      end
    end

    context 'when the divider is 1' do
      before { counter.change_period(divider: 1, shift: 0, dot: 0) }

      context 'and the note starts with a block' do
        it 'waits for 2 blocks the first time' do
          counter.run(800)
          counter.start(800, playing: false, converter_on: true)

          expect(counter.next_step_dot).to eq(820)
        end

        it 'waits for 1 block after another note' do
          counter.run(800)
          counter.start(800, playing: false, converter_on: true)
          counter.run(808)
          counter.start(808, playing: false, converter_on: true)

          expect(counter.next_step_dot).to eq(820)
        end

        it 'waits for 1 block during another note, with a shift of 0' do
          counter.run(800)
          counter.start(800, playing: false, converter_on: true)
          counter.run(808)
          counter.start(808, playing: true, converter_on: true)

          expect(counter.next_step_dot).to eq(820)
        end

        # The value is 0, and the bit 1 goes on at the second count.
        it 'waits for 2 blocks during another note, with another shift' do
          counter.change_period(divider: 1, shift: 1, dot: 0)
          counter.run(800)
          counter.start(800, playing: false, converter_on: true)
          counter.run(808)
          counter.start(808, playing: true, converter_on: true)

          expect(counter.next_step_dot).to eq(828 + 8)
        end
      end

      context 'and the note starts 2 dots after a block' do
        it 'waits for 1 block' do
          counter.run(802)
          counter.start(802, playing: false, converter_on: true)

          expect(counter.next_step_dot).to eq(820)
        end

        it 'waits only for the next middle during another note' do
          counter.run(802)
          counter.start(802, playing: true, converter_on: true)

          expect(counter.next_step_dot).to eq(812)
        end
      end

      context 'and the note starts in the middle of a block' do
        it 'waits for 1 block' do
          counter.run(804)
          counter.start(804, playing: false, converter_on: true)

          expect(counter.next_step_dot).to eq(820)
        end
      end

      context 'and the note starts 2 dots before a block' do
        it 'waits for 2 blocks' do
          counter.run(806)
          counter.start(806, playing: false, converter_on: true)

          expect(counter.next_step_dot).to eq(828)
        end

        it 'waits for 1 block during another note' do
          counter.run(806)
          counter.start(806, playing: true, converter_on: true)

          expect(counter.next_step_dot).to eq(820)
        end
      end

      # After a change back to the normal speed, the CPU may look between two ticks of the sound.
      context 'and the note starts an odd number of dots after a block' do
        it 'counts from the dot before' do
          counter.run(803)
          counter.start(803, playing: false, converter_on: true)

          expect(counter.next_step_dot).to eq(821)
        end
      end

      # The first count of the first note is at 820, and the start of the second one is at the block before.
      context 'and a count comes in the middle of the block, during another note' do
        before do
          counter.run(800)
          counter.start(800, playing: false, converter_on: true)
          counter.run(816)
        end

        it 'counts at once, and the next count comes a block sooner', :aggregate_failures do
          expect { |block| counter.start(816, playing: true, converter_on: true, &block) }.to yield_control
          expect(counter.next_step_dot).to eq(820 + 8)
        end
      end

      context 'and a count comes in the middle of the block, after the first of another note' do
        before do
          counter.run(800)
          counter.start(800, playing: false, converter_on: true)
          counter.run(824)
        end

        it 'counts at once, and the next count comes as always', :aggregate_failures do
          expect { |block| counter.start(824, playing: true, converter_on: true, &block) }.not_to yield_control
          expect(counter.next_step_dot).to eq(836)
        end
      end
    end

    context 'when the divider is 0' do
      context 'and the note starts in the middle or at the start of a block' do
        it 'counts 12 dots later' do
          counter.run(804)
          counter.start(804, playing: false, converter_on: true)

          expect(counter.next_step_dot).to eq(816)
        end

        it 'counts much later after a note with no power in the converter' do
          counter.run(800)
          counter.start(800, playing: false, converter_on: false)
          counter.run(808)
          counter.start(808, playing: false, converter_on: true)

          expect(counter.next_step_dot).to eq(808 + 68)
        end

        it 'counts as with a divider of 8 when a count was 4 dots away, during another note' do
          counter.run(804)
          counter.start(804, playing: false, converter_on: true)
          counter.run(824)
          counter.start(824, playing: true, converter_on: true)

          expect(counter.next_step_dot).to eq(824 + 68 + 4)
        end
      end

      context 'and the note starts between them' do
        it 'counts 14 dots later the first time' do
          counter.run(802)
          counter.start(802, playing: false, converter_on: true)

          expect(counter.next_step_dot).to eq(816)
        end

        it 'counts 10 dots later after another note' do
          counter.run(802)
          counter.start(802, playing: false, converter_on: true)
          counter.run(806)
          counter.start(806, playing: false, converter_on: true)

          expect(counter.next_step_dot).to eq(816)
        end
      end
    end
  end

  describe '#next_step_dot' do
    subject(:counter) { described_class.new(sequencer:) }

    let(:sequencer) { instance_double(Ruby::Gbc::Apu::Sequencer) }

    before { allow(sequencer).to receive(:dots_on) { |dot| dot } }

    context 'when no note started' do
      it('never comes') { expect(counter.next_step_dot).to eq(Ruby::Gbc::NEVER) }
    end

    context 'when the bit to watch is past the last' do
      before do
        counter.change_period(divider: 2, shift: 14, dot: 0)
        counter.start(800, playing: false, converter_on: true)
      end

      it('never comes') { expect(counter.next_step_dot).to eq(Ruby::Gbc::NEVER) }
    end

    # The bit 3 goes on at the eighth count, and then at every 16.
    context 'when the shift is 3' do
      before do
        counter.change_period(divider: 2, shift: 3, dot: 0)
        counter.run(800)
        counter.start(800, playing: false, converter_on: true)
      end

      it 'comes when that bit goes on', :aggregate_failures do
        expect(counter.next_step_dot).to eq(820 + (7 * 16))
        counter.run(820 + (7 * 16) - 1)
        expect(counter.next_step_dot).to eq(820 + (7 * 16))
        counter.run(820 + (7 * 16))
        expect(counter.next_step_dot).to eq(820 + (23 * 16))
      end
    end
  end

  describe '#stop' do
    subject(:counter) { described_class.new(sequencer:) }

    let(:sequencer) { instance_double(Ruby::Gbc::Apu::Sequencer) }

    before { allow(sequencer).to receive(:dots_on) { |dot| dot } }

    context 'when the divider is 0' do
      before do
        counter.run(804)
        counter.start(804, playing: false, converter_on: true)
      end

      it('goes on') { expect { counter.stop(808) }.not_to change(counter, :next_step_dot).from(816) }
    end

    context 'when there is a divider' do
      before do
        counter.change_period(divider: 2, shift: 0, dot: 0)
        counter.run(800)
        counter.start(800, playing: false, converter_on: true)
      end

      it 'stops' do
        expect { counter.stop(808) }.to change(counter, :next_step_dot).to(Ruby::Gbc::NEVER)
      end

      # What was left until the count at 820 stays, so 2 dots before it there is still a count to take.
      it 'keeps what was left until the next count' do
        counter.run(812)
        counter.stop(812)
        counter.run(900)
        counter.start(900, playing: false, converter_on: true)

        expect(counter.next_step_dot).to eq(900 + 24)
      end

      it 'counts once when a count was up to 4 dots away' do
        counter.run(816)
        counter.stop(816)
        counter.run(900)
        counter.start(900, playing: false, converter_on: true)

        expect(counter.next_step_dot).to eq(900 + 24 + 16)
      end
    end
  end

  describe '#change_period' do
    subject(:counter) { described_class.new(sequencer:) }

    let(:sequencer) { instance_double(Ruby::Gbc::Apu::Sequencer) }

    before { allow(sequencer).to receive(:dots_on) { |dot| dot } }

    context 'when the divider changes between counts' do
      before do
        counter.change_period(divider: 2, shift: 0, dot: 0)
        counter.run(800)
        counter.start(800, playing: false, converter_on: true)
        counter.run(810)
      end

      it 'leaves the next count where it was, and uses it from there on', :aggregate_failures do
        counter.change_period(divider: 4, shift: 0, dot: 810) { nil }
        expect(counter.next_step_dot).to eq(820)
        counter.run(820)
        expect(counter.next_step_dot).to eq(820 + 32 + 32)
      end
    end

    context 'when the divider changes with a count' do
      before do
        counter.change_period(divider: 2, shift: 0, dot: 0)
        counter.run(800)
        counter.start(800, playing: false, converter_on: true)
        counter.run(820)
      end

      it 'uses it at once' do
        counter.change_period(divider: 4, shift: 0, dot: 820) { nil }

        expect(counter.next_step_dot).to eq(820 + 32 + 32)
      end

      it 'uses it at once when it is 0 too' do
        counter.change_period(divider: 0, shift: 0, dot: 820) { nil }

        expect(counter.next_step_dot).to eq(820 + 4 + 4)
      end
    end

    # The value is 5, %0101: the bits 0 and 2 are on, and all from the bit 4 on are off.
    context 'when the shift changes' do
      before do
        counter.change_period(divider: 2, shift: 0, dot: 0)
        counter.run(800)
        counter.start(800, playing: false, converter_on: true)
        counter.run(820 + (4 * 16) + 1)
      end

      context 'and it is the same' do
        it 'takes no step' do
          expect { |block| counter.change_period(divider: 2, shift: 0, dot: 885, &block) }.not_to yield_control
        end
      end

      context 'and the bit goes from on to off' do
        it 'takes no step' do
          expect { |block| counter.change_period(divider: 2, shift: 1, dot: 885, &block) }.not_to yield_control
        end
      end

      context 'and the bit goes from on to on' do
        it 'takes no step' do
          expect { |block| counter.change_period(divider: 2, shift: 2, dot: 885, &block) }.not_to yield_control
        end
      end

      context 'and the bit goes from off to on' do
        before { counter.change_period(divider: 2, shift: 1, dot: 885) }

        it 'takes a step' do
          expect { |block| counter.change_period(divider: 2, shift: 2, dot: 885, &block) }.to yield_control
        end
      end

      context 'and the bit goes from off to off' do
        before { counter.change_period(divider: 2, shift: 1, dot: 885) }

        it 'takes no step' do
          expect { |block| counter.change_period(divider: 2, shift: 3, dot: 885, &block) }.not_to yield_control
        end
      end
    end

    # The highest bit of the shift changes first: from 8 to 1 it passes by 0, and from 1 to 8 by 9.
    context 'when the bit in between is another' do
      before do
        counter.change_period(divider: 0, shift: 0, dot: 0)
        counter.run(804)
        counter.start(804, playing: false, converter_on: true)
      end

      # The value is 1.
      it 'takes a step when only that one is on' do
        counter.run(816)
        counter.change_period(divider: 0, shift: 8, dot: 817) { nil }

        expect { |block| counter.change_period(divider: 0, shift: 1, dot: 817, &block) }.to yield_control
      end

      # The value is $102, with the bits 8 and 1 on.
      it 'takes a step when only that one is off, if the highest bit of the shift is' do
        counter.run(816 + (0x101 * 4))
        counter.change_period(divider: 0, shift: 8, dot: 1845) { nil }

        expect { |block| counter.change_period(divider: 0, shift: 1, dot: 1845, &block) }.to yield_control
      end

      it 'takes no step when only that one is off, if the highest bit of the shift is on' do
        counter.run(816 + (0x101 * 4))
        counter.change_period(divider: 0, shift: 1, dot: 1845) { nil }

        expect { |block| counter.change_period(divider: 0, shift: 8, dot: 1845, &block) }.not_to yield_control
      end
    end
  end

  describe '#late?' do
    subject(:counter) { described_class.new(sequencer:) }

    let(:sequencer) { instance_double(Ruby::Gbc::Apu::Sequencer) }

    before { allow(sequencer).to receive(:dots_on) { |dot| dot } }

    context 'when there is a divider' do
      before { counter.change_period(divider: 1, shift: 0, dot: 0) }

      it { expect(counter).not_to be_late(806) }
    end

    context 'when the divider is 0' do
      it('is so 2 dots before a block', :aggregate_failures) do
        expect(counter).not_to be_late(804)
        expect(counter).to be_late(806)
        expect(counter).not_to be_late(808)
      end
    end
  end
end

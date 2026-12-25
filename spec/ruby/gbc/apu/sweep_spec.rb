# frozen_string_literal: true

# The facts are in https://gbdev.io/pandocs/Audio_details.html#pulse-channel-with-sweep-ch1 and
# https://gbdev.io/pandocs/Audio_details.html#obscure-behavior, and the times in
# https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c. Blargg's `04-sweep`, `05-sweep details` and
# `06-overflow on trigger`, and Gambatte's `ch1_init_reset_sweep_counter_timing*` judge them too.
RSpec.describe Ruby::Gbc::Apu::Sweep do
  describe '#trigger' do
    subject(:sweep) { described_class.new(sequencer:) }

    let(:sequencer) { instance_double(Ruby::Gbc::Apu::Sequencer, before_sweep_tick?: false, dots_to_alignment: 0) }

    context 'when nothing is shifted' do
      before do
        sweep.write(0x10, 0, 0)
        sweep.trigger(0x7FF, 100, after_silence: true)
      end

      it('looks at no sum') { expect(sweep.check_dot).to eq(Ruby::Gbc::NEVER) }
    end

    context 'when the period moves 2 places' do
      before { sweep.write(0x02, 0, 0) }

      context 'and it was silent' do
        it 'looks at the sum after 6 dots, 4 for each place and 4 more' do
          expect { sweep.trigger(0x100, 100, after_silence: true) }.to change(sweep, :check_dot).to(118)
        end
      end

      context 'and another note was playing' do
        it 'looks at the sum after 6 dots and 4 for each place' do
          expect { sweep.trigger(0x100, 100, after_silence: false) }.to change(sweep, :check_dot).to(114)
        end
      end

      # At double speed a program can write in the middle of a block.
      context 'and the next block of 4 dots starts 2 dots later' do
        before { allow(sequencer).to receive(:dots_to_alignment).and_return(2) }

        it 'counts from there' do
          expect { sweep.trigger(0x100, 98, after_silence: false) }.to change(sweep, :check_dot).to(114)
        end
      end
    end

    context 'when the note before overflowed' do
      before do
        sweep.write(0x01, 0, 0)
        sweep.trigger(0x7FF, 0, after_silence: true)
        sweep.check(0x7FF)
      end

      it 'forgets it' do
        expect { sweep.trigger(0x100, 100, after_silence: true) }.to change(sweep, :overflowed?).to(false)
      end
    end
  end

  describe '#check' do
    subject(:sweep) { described_class.new(sequencer:) }

    let(:sequencer) { instance_double(Ruby::Gbc::Apu::Sequencer, before_sweep_tick?: false, dots_to_alignment: 0) }

    # $555 and its half are $7FF, the highest period.
    context 'when the sum is the highest period' do
      before do
        sweep.write(0x01, 0, 0)
        sweep.trigger(0x555, 0, after_silence: true)
      end

      it 'does not overflow, and has nothing else to look at', :aggregate_failures do
        expect { sweep.check(0x555) }.to change(sweep, :check_dot).to(Ruby::Gbc::NEVER)
        expect(sweep).not_to be_overflowed
      end
    end

    context 'when the sum goes past the highest period' do
      before { sweep.write(0x01, 0, 0) }

      it 'overflows only then', :aggregate_failures do
        expect { sweep.trigger(0x556, 0, after_silence: true) }.not_to change(sweep, :overflowed?).from(false)
        expect { sweep.check(0x556) }.to change(sweep, :overflowed?).to(true)
      end
    end

    # At the step the part had no place to move, so the new note does not start another.
    context 'when a note started right before' do
      before do
        sweep.write(0x10, 0, 0)
        sweep.trigger(0x7FF, 0, after_silence: true)
        sweep.tick(0x7FF, 100)
        sweep.trigger(0x7FF, 105, after_silence: false)
        sweep.check(0x7FF)
      end

      # The DMG adds 1 to the period, if it has it.
      it 'does not have the period yet' do
        expect { sweep.write(0x70, 0x7FF, 200) }.not_to change(sweep, :overflowed?).from(false)
      end
    end

    context 'when it goes down' do
      before do
        sweep.write(0x09, 0, 0)
        sweep.trigger(0x7FF, 0, after_silence: true)
      end

      it('never overflows') { expect { sweep.check(0x7FF) }.not_to change(sweep, :overflowed?).from(false) }
    end
  end

  describe '#tick' do
    subject(:sweep) { described_class.new(sequencer:) }

    let(:sequencer) { instance_double(Ruby::Gbc::Apu::Sequencer, before_sweep_tick?: false, dots_to_alignment: 0) }

    context 'when the pace is 0' do
      before do
        sweep.write(0x01, 0, 0)
        sweep.trigger(0x100, 0, after_silence: true)
        sweep.check(0x100)
      end

      it 'never changes the period' do
        expect { |block| 16.times { sweep.tick(0x100, 1000, &block) } }.not_to yield_control
      end
    end

    context 'when the pace is 2' do
      before do
        sweep.write(0x21, 0, 0)
        sweep.trigger(0x100, 0, after_silence: true)
        sweep.check(0x100)
      end

      # $100 and its half.
      it 'adds a part of the period to it at the second tick', :aggregate_failures do
        expect { |block| sweep.tick(0x100, 1000, &block) }.not_to yield_control
        expect { |block| sweep.tick(0x100, 2000, &block) }.to yield_with_args(0x180)
      end

      # $180 and its half are $240, and the sum that comes after it is $360.
      it 'has the next sum 6 dots later and 4 for each place', :aggregate_failures do
        2.times { sweep.tick(0x100, 2000) { nil } }
        expect(sweep.check_dot).to eq(2010)
        sweep.check(0x180)

        expect { |block| 2.times { sweep.tick(0x180, 3000, &block) } }.to yield_with_args(0x240)
      end
    end

    context 'when the step comes 2 dots before a block of 4' do
      before do
        allow(sequencer).to receive(:dots_to_alignment).and_return(2)
        sweep.write(0x11, 0, 0)
        sweep.trigger(0x100, 0, after_silence: true)
        sweep.check(0x100)
      end

      it 'counts from the block that is going on' do
        expect { sweep.tick(0x100, 1002) { nil } }.to change(sweep, :check_dot).to(1010)
      end
    end

    context 'when the note started right before a tick' do
      before do
        allow(sequencer).to receive(:before_sweep_tick?).and_return(true)
        sweep.write(0x11, 0, 0)
        sweep.trigger(0x100, 0, after_silence: true)
        sweep.check(0x100)
      end

      it 'does not count that one', :aggregate_failures do
        expect { |block| sweep.tick(0x100, 1000, &block) }.not_to yield_control
        expect { |block| sweep.tick(0x100, 2000, &block) }.to yield_with_args(0x180)
      end
    end

    context 'when it goes down' do
      before do
        sweep.write(0x1A, 0, 0)
        sweep.trigger(0x100, 0, after_silence: true)
        sweep.check(0x100)
      end

      it 'takes a part of the period from it' do
        expect { |block| sweep.tick(0x100, 1000, &block) }.to yield_with_args(0x0C0)
      end
    end

    context 'when nothing is shifted' do
      before do
        sweep.write(0x10, 0, 0)
        sweep.trigger(0x3FF, 0, after_silence: true)
      end

      context 'and twice the period fits' do
        it 'leaves the period', :aggregate_failures do
          expect { |block| sweep.tick(0x3FF, 1000, &block) }.not_to yield_control
          expect { sweep.check(0x3FF) }.not_to change(sweep, :overflowed?).from(false)
        end
      end

      context 'and twice the period does not fit' do
        it 'leaves the period, and overflows 6 dots later', :aggregate_failures do
          expect { |block| sweep.tick(0x400, 1000, &block) }.not_to yield_control
          expect(sweep.check_dot).to eq(1006)
          expect { sweep.check(0x400) }.to change(sweep, :overflowed?).to(true)
        end
      end
    end

    # $400 → $600, and $900 would come after it.
    context 'when the new period fits, but the one after it does not' do
      before do
        sweep.write(0x11, 0, 0)
        sweep.trigger(0x400, 0, after_silence: true)
        sweep.check(0x400)
      end

      it 'takes the new one, and overflows after it', :aggregate_failures do
        expect { |block| sweep.tick(0x400, 1000, &block) }.to yield_with_args(0x600)
        expect { sweep.check(0x600) }.to change(sweep, :overflowed?).to(true)
      end
    end
  end

  describe '#write' do
    subject(:sweep) { described_class.new(sequencer:) }

    let(:sequencer) { instance_double(Ruby::Gbc::Apu::Sequencer, before_sweep_tick?: false, dots_to_alignment: 0) }

    context 'when it goes from down to up' do
      context 'but nothing was computed since the trigger' do
        before do
          sweep.write(0x18, 0, 0)
          sweep.trigger(0x100, 0, after_silence: true)
        end

        it('goes on') { expect { sweep.write(0x10, 0x100, 100) }.not_to change(sweep, :overflowed?).from(false) }
      end

      context 'and a sum was seen since the trigger' do
        before do
          sweep.write(0x19, 0, 0)
          sweep.trigger(0x100, 0, after_silence: true)
          sweep.check(0x100)
        end

        it 'silences the channel' do
          expect { sweep.write(0x11, 0x100, 100) }.to change(sweep, :overflowed?).to(true)
        end
      end
    end

    # $555 and its half are $7FF, and the DMG adds 1.
    context 'when it goes up as before, and the last sum was the highest period' do
      before do
        sweep.write(0x71, 0, 0)
        sweep.trigger(0x555, 0, after_silence: true)
        sweep.check(0x555)
      end

      it 'silences the channel' do
        expect { sweep.write(0x71, 0x555, 100) }.to change(sweep, :overflowed?).to(true)
      end
    end

    context 'when a part is on its way' do
      before { sweep.write(0x72, 0, 0) }

      # 4 dots were left, of 18.
      it 'stops it while nothing is shifted', :aggregate_failures do
        sweep.trigger(0x100, 100, after_silence: true)
        expect { sweep.write(0x70, 0x100, 114) }.to change(sweep, :check_dot).to(Ruby::Gbc::NEVER)
        expect { sweep.write(0x72, 0x100, 200) }.to change(sweep, :check_dot).to(204)
      end
    end

    context 'when a part with no place to move is on its way' do
      before do
        sweep.write(0x10, 0, 0)
        sweep.trigger(0x100, 0, after_silence: true)
        sweep.tick(0x100, 1000)
      end

      it('lets it go on') { expect { sweep.write(0x70, 0x100, 1002) }.not_to change(sweep, :check_dot).from(1006) }
    end

    context 'when it gives a pace after the ticks of the one before' do
      before do
        sweep.write(0x01, 0, 0)
        sweep.trigger(0x100, 0, after_silence: true)
        sweep.check(0x100)
      end

      it 'takes a step at once' do
        expect { |block| sweep.write(0x11, 0x100, 100, &block) }.to yield_with_args(0x180)
      end
    end

    # The part is still the half of $400, and not of the period that comes from it.
    context 'when it takes a step right after the note starts' do
      before do
        sweep.write(0x01, 0, 0)
        sweep.trigger(0x400, 0, after_silence: true)
        sweep.write(0x11, 0x400, 1) { nil }
        sweep.check(0x200)
      end

      it('has the part of before in the next step') do
        expect { |block| sweep.tick(0x200, 1000, &block) }.to yield_with_args(0x400)
      end
    end
  end
end

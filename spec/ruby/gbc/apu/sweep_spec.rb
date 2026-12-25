# frozen_string_literal: true

# The facts are in https://gbdev.io/pandocs/Audio_details.html#pulse-channel-with-sweep-ch1 and
# https://gbdev.io/pandocs/Audio_details.html#obscure-behavior; Blargg's `04-sweep`, `05-sweep details` and
# `06-overflow on trigger` judge them too.
RSpec.describe Ruby::Gbc::Apu::Sweep do
  describe '#trigger' do
    subject(:sweep) { described_class.new }

    # $555 and its half are $7FF, the highest period.
    context 'when the part added leaves the highest period' do
      before { sweep.write(0x01) }

      it 'does not overflow' do
        expect { sweep.trigger(0x555, before_tick: false) }
          .not_to change(sweep, :overflowed?).from(false)
      end
    end

    context 'when the part added goes past the highest period' do
      before { sweep.write(0x01) }

      it 'overflows at once' do
        expect { sweep.trigger(0x556, before_tick: false) }
          .to change(sweep, :overflowed?).to(true)
      end
    end

    context 'when the period would overflow, but nothing is shifted' do
      before { sweep.write(0x10) }

      it 'does not look' do
        expect { sweep.trigger(0x7FF, before_tick: false) }
          .not_to change(sweep, :overflowed?).from(false)
      end
    end

    context 'when the note before overflowed' do
      before do
        sweep.write(0x01)
        sweep.trigger(0x7FF, before_tick: false)
      end

      it('forgets it') { expect { sweep.trigger(0x100, before_tick: false) }.to change(sweep, :overflowed?).to(false) }
    end
  end

  describe '#tick' do
    subject(:sweep) { described_class.new }

    context 'when the pace is 0' do
      before do
        sweep.write(0x01)
        sweep.trigger(0x100, before_tick: false)
      end

      it 'changes nothing', :aggregate_failures do
        expect(Array.new(16) { sweep.tick }).to all(be(false)).and have_attributes(size: 16)
        expect(sweep.period).to eq(0x100)
      end
    end

    context 'when the pace is 2' do
      before do
        sweep.write(0x21)
        sweep.trigger(0x100, before_tick: false)
      end

      it 'adds a part of the period to it at every second tick', :aggregate_failures do
        expect(Array.new(4) { sweep.tick }).to eq([false, true, false, true])
        expect(sweep.period).to eq(0x240)
      end
    end

    context 'when the note started right before a tick' do
      before do
        sweep.write(0x21)
        sweep.trigger(0x100, before_tick: true)
      end

      it('does not count that one') { expect(Array.new(5) { sweep.tick }).to eq([false, false, true, false, true]) }
    end

    context 'when it goes down' do
      before do
        sweep.write(0x1A)
        sweep.trigger(0x100, before_tick: false)
      end

      it('takes a part of the period from it') { expect { sweep.tick }.to change(sweep, :period).to(0x0C0) }
    end

    context 'when nothing is shifted' do
      context 'and twice the period fits' do
        before do
          sweep.write(0x10)
          sweep.trigger(0x3FF, before_tick: false)
        end

        it 'leaves the period', :aggregate_failures do
          expect(sweep.tick).to be(false)
          expect(sweep).to have_attributes(period: 0x3FF, overflowed?: false)
        end
      end

      context 'and twice the period does not fit' do
        before do
          sweep.write(0x10)
          sweep.trigger(0x400, before_tick: false)
        end

        it('overflows all the same') { expect { sweep.tick }.to change(sweep, :overflowed?).to(true) }
      end
    end

    # $400 → $600, and $900 would come after it.
    context 'when the new period fits, but the one after it does not' do
      before do
        sweep.write(0x11)
        sweep.trigger(0x400, before_tick: false)
      end

      it 'takes the new one, and overflows', :aggregate_failures do
        expect(sweep.tick).to be(true)
        expect(sweep).to have_attributes(period: 0x600, overflowed?: true)
      end
    end

    context 'when the pace was 0 and the shift too at the trigger' do
      before do
        sweep.write(0x00)
        sweep.trigger(0x100, before_tick: false)
        sweep.write(0x11)
      end

      it('does not work until the next note') { expect { 16.times { sweep.tick } }.not_to change(sweep, :period) }
    end
  end

  describe '#write' do
    subject(:sweep) { described_class.new }

    context 'when it goes from down to up' do
      context 'but nothing was computed since the trigger' do
        before do
          sweep.write(0x18)
          sweep.trigger(0x100, before_tick: false)
        end

        it('goes on') { expect { sweep.write(0x10) }.not_to change(sweep, :overflowed?).from(false) }
      end

      context 'and a period was computed since the trigger' do
        before do
          sweep.write(0x19)
          sweep.trigger(0x100, before_tick: false)
        end

        it('silences the channel') { expect { sweep.write(0x11) }.to change(sweep, :overflowed?).to(true) }
      end
    end
  end
end

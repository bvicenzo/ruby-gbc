# frozen_string_literal: true

# https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, channel_1_restart_hold and GB_IO_NR10, and SameSuite's
# `channel_1_sweep*`. What is as on the DMG is in the spec of `Ruby::Gbc::Apu::Sweep`.
RSpec.describe Ruby::Gbc::Cgb::Sound::Sweep do
  describe '#write' do
    subject(:sweep) { described_class.new(sequencer:) }

    let(:sequencer) { instance_double(Ruby::Gbc::Apu::Sequencer, before_sweep_tick?: false, dots_to_alignment: 0) }

    # $555 and its half are $7FF. The DMG adds 1 more.
    context 'when it goes up as before, and the last sum was the highest period' do
      before do
        sweep.write(0x71, 0, 0)
        sweep.trigger(0x555, 0, after_silence: true)
        sweep.check(0x555)
      end

      it('goes on') { expect { sweep.write(0x71, 0x555, 100) }.not_to change(sweep, :overflowed?).from(false) }
    end

    context 'when it goes from down to up after a sum that went down' do
      before do
        sweep.write(0x79, 0, 0)
        sweep.trigger(0x100, 0, after_silence: true)
        sweep.check(0x100)
      end

      it 'silences the channel' do
        expect { sweep.write(0x71, 0x100, 100) }.to change(sweep, :overflowed?).to(true)
      end
    end
  end

  # The part of $400 is $200. A step takes the period to $200, and the part of that is $100.
  describe '#trigger' do
    subject(:sweep) { described_class.new(sequencer:) }

    let(:sequencer) { instance_double(Ruby::Gbc::Apu::Sequencer, before_sweep_tick?: false, dots_to_alignment: 0) }

    before do
      sweep.write(0x01, 0, 0)
      sweep.trigger(0x400, 0, after_silence: true)
    end

    it 'does not have the period 5 dots later' do
      sweep.write(0x11, 0x400, 5) { nil }
      sweep.check(0x200)

      expect { |block| sweep.tick(0x200, 1000, &block) }.to yield_with_args(0x400)
    end

    it 'has the period 6 dots later' do
      sweep.write(0x11, 0x400, 6) { nil }
      sweep.check(0x200)

      expect { |block| sweep.tick(0x200, 1000, &block) }.to yield_with_args(0x300)
    end
  end
end

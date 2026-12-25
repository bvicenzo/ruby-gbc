# frozen_string_literal: true

# The facts are in https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, GB_IO_NR42 to GB_IO_NR44, and SameSuite's
# `channel_4_*` judge them. What is as on the DMG is in the spec of `Ruby::Gbc::Apu::Noise`.
#
# With a divider of 2 and a shift of 0, the first step of a note that starts with a block comes 20 dots later, and the
# next ones come every 32. The short register, of 7 bits, is high for the first time at the seventh step.
RSpec.describe Ruby::Gbc::Cgb::Sound::Noise do
  describe '#write' do
    subject(:channel) { described_class.new(3, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil, disconnect: nil) }
    let(:sequencer) do
      instance_double(Ruby::Gbc::Apu::Sequencer, between_length_ticks?: false, before_envelope_tick?: false)
    end

    before do
      allow(sequencer).to receive(:dots_on) { |dot| dot }
      channel.write(described_class::ENVELOPE, 0xF0, 0)
    end

    context 'when a note starts' do
      context 'and it is the first' do
        before do
          channel.write(described_class::PERIOD, 0b0000_1010, 0)
          channel.write(described_class::CONTROL, 0x80, 0)
        end

        it 'takes its steps at the times of the counter', :aggregate_failures do
          channel.run(211)
          expect(mixer).not_to have_received(:play).with(3, 15, anything)
          channel.run(212)
          expect(mixer).to have_received(:play).with(3, 15, 212)
        end
      end

      # The counter was at 1, so the bit to watch goes off at the count that is 20 dots later, and on at the next.
      context 'and the counter counted once for another' do
        before do
          channel.write(described_class::PERIOD, 0b0000_1010, 0)
          channel.write(described_class::CONTROL, 0x80, 0)
          channel.run(24)
          channel.write(described_class::CONTROL, 0x80, 24)
        end

        it 'goes on from there' do
          channel.run(24 + 20 + 16 + (6 * 32))

          expect(mixer).to have_received(:play).with(3, 15, 24 + 20 + 16 + (6 * 32))
        end
      end

      # The register has %0101_0101, which is high again two steps later. With 0 it would take more.
      context 'and another was playing, with a divider of 0, 2 dots before a block' do
        before do
          channel.write(described_class::CONTROL, 0x80, 0)
          channel.run(14)
          channel.write(described_class::CONTROL, 0x80, 14)
        end

        it 'does not start with the register at 0' do
          channel.run(36)

          expect(mixer).to have_received(:play).with(3, 15, 36)
        end
      end

      context 'and the converter lost its power during the one before' do
        before do
          channel.write(described_class::PERIOD, 0b0000_1010, 0)
          channel.write(described_class::CONTROL, 0x80, 0)
          channel.write(described_class::ENVELOPE, 0x00, 8)
          channel.write(described_class::ENVELOPE, 0xF0, 800)
          channel.write(described_class::CONTROL, 0x80, 800)
        end

        it 'finds the counter where it stopped' do
          channel.run(1012)

          expect(mixer).to have_received(:play).with(3, 15, 1012)
        end
      end

      context 'and the converter has no power' do
        before do
          channel.write(described_class::ENVELOPE, 0x00, 0)
          channel.write(described_class::CONTROL, 0x80, 0)
        end

        it { expect(channel).not_to be_on }
      end
    end

    # After 6 steps the counter is at %1011: the bit 2 is off, and the bit 3 is on.
    context 'when the period changes, and that takes the bit to watch from off to on' do
      before do
        channel.write(described_class::PERIOD, 0b0000_1010, 0)
        channel.write(described_class::CONTROL, 0x80, 0)
        channel.run(181)
        channel.write(described_class::PERIOD, 0b0010_1010, 181)
      end

      it 'takes a step at once' do
        channel.write(described_class::PERIOD, 0b0011_1010, 181)

        expect(mixer).to have_received(:play).with(3, 15, 181)
      end
    end

    context 'when the period changes with no note' do
      before do
        channel.write(described_class::PERIOD, 0b0000_1010, 0)
        channel.write(described_class::CONTROL, 0xC0, 0)
        channel.write(described_class::LENGTH, 63, 0)
        channel.run(181)
        channel.tick_length(181)
        channel.write(described_class::PERIOD, 0b0010_1010, 182)
      end

      it 'plays nothing' do
        channel.write(described_class::PERIOD, 0b0011_1010, 182)

        expect(mixer).not_to have_received(:play).with(3, anything, 182)
      end
    end
  end

  describe '#turn_off_power' do
    subject(:channel) { described_class.new(3, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil, disconnect: nil) }
    let(:sequencer) do
      instance_double(Ruby::Gbc::Apu::Sequencer, between_length_ticks?: false, before_envelope_tick?: false)
    end

    before do
      allow(sequencer).to receive(:dots_on) { |dot| dot }
      channel.write(described_class::LENGTH, 63, 0)
      channel.turn_off_power(0)
      channel.load_length(63)
    end

    it 'loses the length, and does not take another without power' do
      channel.write(described_class::ENVELOPE, 0xF0, 0)
      channel.write(described_class::CONTROL, 0xC0, 0)

      expect { channel.tick_length(100) }.not_to change(channel, :on?).from(true)
    end
  end
end

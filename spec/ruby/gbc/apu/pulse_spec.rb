# frozen_string_literal: true

# The facts are in https://gbdev.io/pandocs/Audio_Registers.html#sound-channel-1--pulse-with-period-sweep and
# https://gbdev.io/pandocs/Audio_details.html#pulse-channels-ch1-ch2. A step of the wave lasts 4 dots for each unit from
# the period to 2048, so with a period of $7FF it lasts 4 dots. The first step of a note lasts 8 dots more, or 4 when
# another note was playing (https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c).
RSpec.describe Ruby::Gbc::Apu::Pulse do
  describe '#write' do
    subject(:channel) { described_class.new(1, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil, disconnect: nil) }
    let(:sequencer) { instance_double(Ruby::Gbc::Apu::Sequencer, before_envelope_tick?: false) }

    before { allow(sequencer).to receive(:between_length_ticks?).and_return(false) }

    context 'when a note starts' do
      context 'but the converter is off' do
        before do
          channel.write(described_class::ENVELOPE, 0x07, 0)
          channel.write(described_class::CONTROL, 0x80, 0)
        end

        it { expect(channel).not_to be_on }
      end

      context 'and the converter is on' do
        before do
          channel.write(described_class::ENVELOPE, 0xF0, 0)
          channel.write(described_class::CONTROL, 0x80, 0)
        end

        it { expect(channel).to be_on }
      end
    end

    # Only the first channel has something there, its sweep.
    context 'when it goes to the first register' do
      before { channel.write(0, 0xFF, 0) }

      it('changes nothing') { expect(channel).not_to be_on }
    end

    context 'when the converter is turned off during a note' do
      before do
        channel.write(described_class::ENVELOPE, 0xF0, 0)
        channel.write(described_class::CONTROL, 0x80, 0)
        channel.write(described_class::ENVELOPE, 0x00, 8)
      end

      it 'ends the note, and disconnects the channel', :aggregate_failures do
        expect(channel).not_to be_on
        expect(mixer).to have_received(:disconnect).with(1, 8)
      end
    end

    context 'when the converter is turned on with no note' do
      before { channel.write(described_class::ENVELOPE, 0xF0, 8) }

      it 'plays a digital 0', :aggregate_failures do
        expect(channel).not_to be_on
        expect(mixer).to have_received(:play).with(1, 0, 8)
      end
    end

    context 'when turning the length on ends the note' do
      before do
        allow(sequencer).to receive(:between_length_ticks?).and_return(true)
        channel.write(described_class::LENGTH, 63, 0)
        channel.write(described_class::ENVELOPE, 0xF0, 0)
        channel.write(described_class::CONTROL, 0x80, 0)
        channel.write(described_class::CONTROL, 0x40, 0)
      end

      it { expect(channel).not_to be_on }
    end

    context 'when the volume is changed by hand during a note' do
      before do
        channel.write(described_class::LENGTH, 0b1100_0000, 0)
        channel.write(described_class::ENVELOPE, 0x58, 0)
        channel.write(described_class::PERIOD_LOW, 0xFF, 0)
        channel.write(described_class::CONTROL, 0x87, 0)
        channel.run(12)
        channel.write(described_class::ENVELOPE, 0x08, 13)
      end

      it('is heard at once') { expect(mixer).to have_received(:play).with(1, 6, 13) }
    end
  end

  describe '#run' do
    subject(:channel) { described_class.new(0, mixer:, sequencer:) }

    let(:sequencer) do
      instance_double(Ruby::Gbc::Apu::Sequencer, between_length_ticks?: false, before_envelope_tick?: false)
    end

    context 'when there is no note' do
      let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil) }

      it 'plays nothing' do
        channel.run(1000)

        expect(mixer).not_to have_received(:play)
      end
    end

    context 'when a note plays' do
      let(:mixer) { Ruby::Gbc::Apu::Mixer.new(buffer) }
      # A sample for each step of the wave.
      let(:buffer) { Ruby::Gbc::Apu::SampleBuffer.new(rate: Ruby::Gbc::Apu::SampleBuffer::DOTS_PER_SECOND / 4) }
      let(:high) { -Ruby::Gbc::Apu::Mixer::LOUDNESS * 15 }
      let(:low) { Ruby::Gbc::Apu::Mixer::LOUDNESS * 15 }

      before do
        mixer.pan(0b0000_0001, 0)
        channel.write(described_class::LENGTH, duty, 0)
        channel.write(described_class::ENVELOPE, 0xF0, 0)
        channel.write(described_class::PERIOD_LOW, 0xFF, 0)
        channel.write(described_class::CONTROL, 0x87, 0)
        channel.run(4 * 18)
      end

      context 'and its duty is 12.5%' do
        let(:duty) { 0b0000_0000 }

        it 'is high in the last of the 8 steps' do
          expect(buffer.finish(4 * 18).each_slice(2).map(&:last))
            .to eq([low, low, *([low, low, low, low, low, low, low, high] * 2)])
        end
      end

      # The first step is always low in the first note.
      context 'and its duty is 25%' do
        let(:duty) { 0b0100_0000 }

        it 'is high in the last step and in the first' do
          expect(buffer.finish(4 * 18).each_slice(2).map(&:last))
            .to eq([low, low, low, low, low, low, low, low, low, high, high, low, low, low, low, low, low, high])
        end
      end

      context 'and its duty is 50%' do
        let(:duty) { 0b1000_0000 }

        it 'is high in the last three steps and in the first' do
          expect(buffer.finish(4 * 18).each_slice(2).map(&:last))
            .to eq([low, low, low, low, low, low, low, high, high, high, high, low, low, low, low, high, high, high])
        end
      end

      context 'and its duty is 75%' do
        let(:duty) { 0b1100_0000 }

        it 'is low in the first step and in the last' do
          expect(buffer.finish(4 * 18).each_slice(2).map(&:last))
            .to eq([low, low, *([low, high, high, high, high, high, high, low] * 2)])
        end
      end
    end

    context 'when the period changes during a note' do
      let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil) }

      before do
        channel.write(described_class::LENGTH, 0b1100_0000, 0)
        channel.write(described_class::ENVELOPE, 0xF0, 0)
        channel.write(described_class::PERIOD_LOW, 0xFE, 0)
        channel.write(described_class::CONTROL, 0x87, 0)
        channel.write(described_class::PERIOD_LOW, 0xFF, 0)
      end

      it 'waits for the end of the step', :aggregate_failures do
        channel.run(15)
        expect(mixer).not_to have_received(:play).with(0, 15, anything)
        channel.run(16 + (6 * 4))
        expect(mixer).to have_received(:play).with(0, 15, 16)
        expect(mixer).to have_received(:play).with(0, 0, 16 + (6 * 4))
      end
    end

    # The counter takes the period at that dot, and finds the new one (apu.c, just_reloaded).
    context 'when the period changes together with a step' do
      let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil) }

      before do
        channel.write(described_class::LENGTH, 0b1100_0000, 0)
        channel.write(described_class::ENVELOPE, 0xF0, 0)
        channel.write(described_class::CONTROL, 0x87, 0)
        channel.run(8 + 1024)
        channel.write(described_class::PERIOD_LOW, 0xFF, 8 + 1024)
      end

      it 'uses the new one at once', :aggregate_failures do
        channel.run(8 + 1024 + (6 * 4))

        expect(mixer).to have_received(:play).with(0, 15, 8 + 1024 + 4)
        expect(mixer).to have_received(:play).with(0, 0, 8 + 1024 + (6 * 4))
      end
    end

    # Gambatte's `ch1_duty0_to_duty3_pos3_2` judges it.
    context 'when the duty changes during a note' do
      let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil) }

      before do
        channel.write(described_class::LENGTH, 0b0000_0000, 0)
        channel.write(described_class::ENVELOPE, 0x80, 0)
        channel.write(described_class::PERIOD_LOW, 0xFF, 0)
        channel.write(described_class::CONTROL, 0x87, 0)
        channel.run(12)
        channel.write(described_class::LENGTH, 0b1100_0000, 13)
      end

      it 'waits for the next step, even if the volume changes first', :aggregate_failures do
        channel.write(described_class::ENVELOPE, 0x80, 14)
        expect(mixer).to have_received(:play).with(0, 0, 14)
        channel.run(16)
        expect(mixer).to have_received(:play).with(0, 9, 16)
      end
    end

    # Nobody hears it, so it is not worth the time of every step.
    context 'when the volume is 0' do
      let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil) }

      before do
        channel.write(described_class::LENGTH, 0b0000_0000, 0)
        channel.write(described_class::ENVELOPE, 0x08, 0)
        channel.write(described_class::PERIOD_LOW, 0xFF, 0)
        channel.write(described_class::CONTROL, 0x87, 0)
        channel.run(8 + (8 * 4 * 5) + (7 * 4))
      end

      it 'keeps its place in the wave' do
        channel.write(described_class::ENVELOPE, 0x18, 8 + (8 * 4 * 5) + (7 * 4))

        expect(mixer).to have_received(:play).with(0, 1, 8 + (8 * 4 * 5) + (7 * 4))
      end
    end

    context 'when a second note starts during the first' do
      let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil) }

      before do
        channel.write(described_class::LENGTH, 0b1100_0000, 0)
        channel.write(described_class::ENVELOPE, 0xF0, 0)
        channel.write(described_class::PERIOD_LOW, 0xFF, 0)
        channel.write(described_class::CONTROL, 0x87, 0)
        channel.run(14)
        channel.write(described_class::CONTROL, 0x87, 14)
      end

      it 'goes on in the wave, and starts the step again', :aggregate_failures do
        channel.run(18 + (5 * 4) + 3)
        expect(mixer).not_to have_received(:play).with(0, 0, 14..)
        channel.run(18 + (6 * 4))
        expect(mixer).to have_received(:play).with(0, 0, 18 + (6 * 4))
      end
    end

    # On the DMG only the end of the converter's power stops the wave
    # (https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, square_clock_active). The last step of the wave, the
    # only high one, starts at the dot 36.
    context 'when a second note starts after the first' do
      let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil, disconnect: nil) }

      before do
        channel.write(described_class::LENGTH, 0b0011_1111, 0)
        channel.write(described_class::ENVELOPE, 0xF0, 0)
        channel.write(described_class::PERIOD_LOW, 0xFF, 0)
        channel.write(described_class::CONTROL, 0xC7, 0)
        channel.run(12)
        channel.tick_length(12)
      end

      context 'and the converter was on all the time' do
        before do
          channel.run(28)
          channel.write(described_class::CONTROL, 0x87, 28)
        end

        it 'goes on in the wave from where it would be', :aggregate_failures do
          expect(mixer).not_to have_received(:play).with(0, 15, anything)
          channel.run(28 + 12 + 4)
          expect(mixer).to have_received(:play).with(0, 15, 28 + 12 + 4)
        end
      end

      context 'and the converter was off for a while' do
        before do
          channel.write(described_class::ENVELOPE, 0x00, 12)
          channel.run(28)
          channel.write(described_class::ENVELOPE, 0xF0, 28)
          channel.write(described_class::CONTROL, 0x87, 28)
        end

        it 'goes on in the wave from where it was' do
          channel.run(28 + 12 + (5 * 4))

          expect(mixer).to have_received(:play).with(0, 15, 28 + 12 + (5 * 4))
        end
      end
    end
  end

  describe '#go_on_from' do
    subject(:channel) { described_class.new(0, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil) }
    let(:sequencer) do
      instance_double(Ruby::Gbc::Apu::Sequencer, between_length_ticks?: false, before_envelope_tick?: false)
    end

    before do
      channel.write(described_class::LENGTH, 0b0000_0000, 0)
      channel.write(described_class::ENVELOPE, 0xF0, 0)
      channel.write(described_class::PERIOD_LOW, 0xFF, 0)
      channel.write(described_class::CONTROL, 0x87, 0)
      channel.go_on_from(wave_step: 5, next_step_dot: 100)
    end

    # At the step 7, which is the second from there.
    it 'goes on in the wave from the step given', :aggregate_failures do
      channel.run(103)
      expect(mixer).not_to have_received(:play).with(0, 15, anything)
      channel.run(104)
      expect(mixer).to have_received(:play).with(0, 15, 104)
    end
  end

  describe '#tick_length' do
    subject(:channel) { described_class.new(0, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil, disconnect: nil) }
    let(:sequencer) do
      instance_double(Ruby::Gbc::Apu::Sequencer, between_length_ticks?: false, before_envelope_tick?: false)
    end

    before do
      channel.write(described_class::LENGTH, 62, 0)
      channel.write(described_class::ENVELOPE, 0xF0, 0)
      channel.write(described_class::CONTROL, 0xC0, 0)
      channel.tick_length(100)
    end

    context 'when the length is not over' do
      it { expect(channel).to be_on }
    end

    context 'when something else ended the note before' do
      before do
        channel.write(described_class::ENVELOPE, 0x00, 150)
        channel.tick_length(200)
      end

      it('plays nothing') { expect(mixer).not_to have_received(:play).with(anything, anything, 200) }
    end

    context 'when the length is over' do
      before { channel.tick_length(200) }

      it 'ends the note, but the converter goes on', :aggregate_failures do
        expect(channel).not_to be_on
        expect(mixer).to have_received(:play).with(0, 0, 200)
      end
    end
  end

  describe '#move_envelope' do
    subject(:channel) { described_class.new(0, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil) }
    let(:sequencer) do
      instance_double(Ruby::Gbc::Apu::Sequencer, between_length_ticks?: false, before_envelope_tick?: false)
    end

    before { channel.write(described_class::ENVELOPE, 0x21, 0) }

    context 'when the volume does not move' do
      before do
        channel.write(described_class::CONTROL, 0x87, 0)
        channel.count_envelope
      end

      it 'plays nothing' do
        channel.move_envelope(13)

        expect(mixer).not_to have_received(:play).with(0, anything, 13)
      end
    end

    context 'when no note plays' do
      before { channel.tap(&:count_envelope).prepare_envelope }

      it 'plays nothing' do
        channel.move_envelope(13)

        expect(mixer).not_to have_received(:play).with(0, anything, 13)
      end
    end

    context 'when the note ends right before the volume moves' do
      before do
        channel.write(described_class::LENGTH, 63, 0)
        channel.write(described_class::CONTROL, 0xC7, 0)
        channel.tap(&:count_envelope).tap(&:prepare_envelope).tick_length(12)
      end

      it 'plays nothing' do
        channel.move_envelope(13)

        expect(mixer).not_to have_received(:play).with(0, anything, 13)
      end
    end

    context 'when a note plays' do
      before do
        channel.write(described_class::LENGTH, 0b1100_0000, 0)
        channel.write(described_class::PERIOD_LOW, 0xFF, 0)
        channel.write(described_class::CONTROL, 0x87, 0)
        channel.run(12)
      end

      it 'is heard at once' do
        channel.tap(&:count_envelope).tap(&:prepare_envelope).move_envelope(13)

        expect(mixer).to have_received(:play).with(0, 1, 13)
      end

      it 'leaves the note on at volume 0', :aggregate_failures do
        2.times { channel.tap(&:count_envelope).tap(&:prepare_envelope).move_envelope(13) }

        expect(mixer).to have_received(:play).with(0, 0, 13)
        expect(channel).to be_on
      end
    end
  end

  describe '#turn_off_power' do
    subject(:channel) { described_class.new(0, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil, disconnect: nil) }
    let(:sequencer) do
      instance_double(Ruby::Gbc::Apu::Sequencer, between_length_ticks?: false, before_envelope_tick?: false)
    end

    before do
      channel.write(described_class::LENGTH, 63, 0)
      channel.write(described_class::ENVELOPE, 0xF0, 0)
      channel.write(described_class::CONTROL, 0xC0, 0)
      channel.turn_off_power(50)
    end

    it 'ends the note and disconnects the channel', :aggregate_failures do
      expect(channel).not_to be_on
      expect(mixer).to have_received(:disconnect).with(0, 50)
    end

    # The DMG only (https://gbdev.io/pandocs/Audio_Registers.html#ff26--audena-audio-master-control, the note about it).
    it 'keeps the length' do
      channel.write(described_class::ENVELOPE, 0xF0, 60)
      channel.write(described_class::CONTROL, 0xC0, 60)

      expect { channel.tick_length(70) }.to change(channel, :on?).from(true).to(false)
    end
  end
end

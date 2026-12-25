# frozen_string_literal: true

# The facts are in https://gbdev.io/pandocs/Audio_Registers.html#sound-channel-4--noise and
# https://gbdev.io/pandocs/Audio_details.html#noise-channel-ch4.
RSpec.describe Ruby::Gbc::Apu::Noise do
  describe '#write' do
    subject(:channel) { described_class.new(3, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil, disconnect: nil) }
    let(:sequencer) do
      instance_double(Ruby::Gbc::Apu::Sequencer, between_length_ticks?: false, before_envelope_tick?: false)
    end

    context 'when a note starts' do
      context 'but the converter is off' do
        before { channel.write(described_class::CONTROL, 0x80, 0) }

        it { expect(channel).not_to be_on }
      end

      context 'and the converter is on' do
        before do
          channel.write(described_class::ENVELOPE, 0xF0, 0)
          channel.write(described_class::CONTROL, 0x80, 0)
        end

        it 'is on, and silent until the first step', :aggregate_failures do
          expect(channel).to be_on
          expect(mixer).to have_received(:play).with(3, 0, 0).at_least(:once)
        end
      end
    end

    # It is the only register that this channel does not have.
    context 'when it goes to the first register' do
      before { channel.write(0, 0xFF, 0) }

      it('changes nothing') { expect(channel).not_to be_on }
    end

    context 'when the length is written' do
      before do
        channel.write(described_class::LENGTH, 0b1111_1111, 0)
        channel.write(described_class::ENVELOPE, 0xF0, 0)
        channel.write(described_class::CONTROL, 0xC0, 0)
      end

      it 'takes the low 6 bits' do
        expect { channel.tick_length(100) }.to change(channel, :on?).from(true).to(false)
      end
    end

    # With a register of 7 bits, the seventh step is the first that is high.
    context 'when the period changes during a note' do
      before do
        channel.write(described_class::ENVELOPE, 0xF0, 0)
        channel.write(described_class::PERIOD, 0b0000_1001, 0)
        channel.write(described_class::CONTROL, 0x80, 0)
        channel.run(6 * 16)
      end

      context 'and gets longer' do
        before { channel.write(described_class::PERIOD, 0b0000_1111, (6 * 16) + 4) }

        it 'waits for the end of the short step' do
          channel.run(7 * 16)

          expect(mixer).to have_received(:play).with(3, 15, 7 * 16)
        end
      end

      context 'and gets shorter' do
        before { channel.write(described_class::PERIOD, 0b0000_1000, (6 * 16) + 4) }

        it 'does not wait for the end of the long step' do
          channel.run(7 * 16)

          expect(mixer).to have_received(:play).with(3, 15, (6 * 16) + 4 + 8)
        end
      end

      context 'and the new shift takes no steps' do
        before { channel.write(described_class::PERIOD, 0b1110_1000, (6 * 16) + 4) }

        it 'stops where it is' do
          channel.run(2**20)

          expect(mixer).not_to have_received(:play).with(3, 15, anything)
        end
      end
    end
  end

  describe '#run' do
    subject(:channel) { described_class.new(3, mixer:, sequencer:) }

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

    # The register starts with zeros. In each step a new bit comes in at the top, a 1 if the two lowest are equal, and
    # the lowest one of what results is what is heard. The numbers below come from doing that by hand.
    context 'when a note plays' do
      let(:mixer) { Ruby::Gbc::Apu::Mixer.new(buffer) }
      # A sample for each step, with a divider of 0 and a shift of 0.
      let(:buffer) { Ruby::Gbc::Apu::SampleBuffer.new(rate: Ruby::Gbc::Apu::SampleBuffer::DOTS_PER_SECOND / 8) }
      let(:heard) { { -Ruby::Gbc::Apu::Mixer::LOUDNESS * 15 => '1', Ruby::Gbc::Apu::Mixer::LOUDNESS * 15 => '0' } }

      before do
        mixer.pan(0b0000_1000, 0)
        channel.write(described_class::ENVELOPE, 0xF0, 0)
        channel.write(described_class::PERIOD, period, 0)
        channel.write(described_class::CONTROL, 0x80, 0)
      end

      context 'and the register has 15 bits' do
        let(:period) { 0b0000_0000 }

        it 'has long runs at first' do
          channel.run(8 * 41)

          expect(buffer.finish(8 * 41).each_slice(2).map { |sample| heard[sample.last] }.join)
            .to eq('00000000000000011111111111111011111111111')
        end
      end

      context 'and the register has 7 bits' do
        let(:period) { 0b0000_1000 }

        it 'has shorter runs, and repeats itself after 127 steps', :aggregate_failures do
          channel.run(8 * 254)
          steps = buffer.finish(8 * 254).each_slice(2).map { |sample| heard[sample.last] }.join

          expect(steps).to start_with('00000001111110111110011110101110000110111')
          expect(steps[127..]).to eq(steps[...127])
        end
      end
    end

    # The seventh step is the first that is high, with a register of 7 bits.
    context 'when the period is written before a note' do
      let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil) }

      before do
        channel.write(described_class::ENVELOPE, 0xF0, 0)
        channel.write(described_class::PERIOD, period, 0)
        channel.write(described_class::CONTROL, 0x80, 0)
        channel.run(2**20)
      end

      context 'and the divider is 0' do
        let(:period) { 0b0000_1000 }

        it('takes a step in 8 dots') { expect(mixer).to have_received(:play).with(3, 15, 7 * 8) }
      end

      context 'and the divider is 3' do
        let(:period) { 0b0000_1011 }

        it('takes a step in 3 times 16') { expect(mixer).to have_received(:play).with(3, 15, 7 * 48) }
      end

      context 'and the shift is 13' do
        let(:period) { 0b1101_1000 }

        it('doubles the step 13 times') { expect(mixer).to have_received(:play).with(3, 15, 7 * (8 << 13)) }
      end

      # https://gbdev.io/pandocs/Audio_Registers.html#ff22--aud4poly-channel-4-frequency--randomness
      context 'and the shift is 14' do
        let(:period) { 0b1110_1000 }

        it('takes no steps') { expect(mixer).not_to have_received(:play).with(3, 15, anything) }
      end
    end

    # Nobody hears it, but the register goes on.
    context 'when the volume is 0' do
      let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil) }

      before do
        channel.write(described_class::ENVELOPE, 0x08, 0)
        channel.write(described_class::PERIOD, 0b0000_1000, 0)
        channel.write(described_class::CONTROL, 0x80, 0)
        channel.run(7 * 8)
      end

      it 'keeps its place' do
        channel.write(described_class::ENVELOPE, 0x18, 60)

        expect(mixer).to have_received(:play).with(3, 1, 60)
      end
    end

    context 'when a second note starts' do
      let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil) }

      before do
        channel.write(described_class::ENVELOPE, 0xF0, 0)
        channel.write(described_class::PERIOD, 0b0000_1000, 0)
        channel.write(described_class::CONTROL, 0x80, 0)
        channel.run(8 * 8)
        channel.write(described_class::CONTROL, 0x80, 8 * 8)
      end

      it 'takes the register back to zeros', :aggregate_failures do
        expect(mixer).to have_received(:play).with(3, 0, 8 * 8)
        channel.run(15 * 8)
        expect(mixer).to have_received(:play).with(3, 15, 15 * 8)
      end
    end
  end
end

# frozen_string_literal: true

# The facts are in https://gbdev.io/pandocs/Audio_details.html#pulse-channel-with-sweep-ch1.
RSpec.describe Ruby::Gbc::Apu::SweptPulse do
  describe '#write' do
    subject(:channel) { described_class.new(0, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil, disconnect: nil) }
    let(:sequencer) do
      instance_double(
        Ruby::Gbc::Apu::Sequencer,
        between_length_ticks?: false,
        before_envelope_tick?: false,
        before_sweep_tick?: false,
        dots_to_alignment: 0,
        delay: 4
      )
    end

    before { channel.write(described_class::ENVELOPE, 0xF0, 0) }

    context 'when a note starts with a period that the sweep would take too high' do
      before do
        channel.write(described_class::SWEEP, 0x01, 0)
        channel.write(described_class::CONTROL, 0x87, 0)
      end

      # 6 dots, 4 for the place that the period moves, and 4 more after a silence.
      it 'ends 14 dots later', :aggregate_failures do
        expect { channel.run(13) }.not_to change(channel, :on?).from(true)
        expect { channel.run(14) }.to change(channel, :on?).to(false)
      end
    end

    context 'when a note starts with a period that the sweep can raise' do
      before do
        channel.write(described_class::SWEEP, 0x01, 0)
        channel.write(described_class::CONTROL, 0x81, 0)
        channel.run(14)
      end

      it { expect(channel).to be_on }
    end

    context 'when the sweep goes from down to up after going down' do
      before do
        channel.write(described_class::SWEEP, 0x19, 0)
        channel.write(described_class::CONTROL, 0x81, 0)
        channel.run(14)
        channel.write(described_class::SWEEP, 0x11, 16)
      end

      it { expect(channel).not_to be_on }
    end
  end

  describe '#tick_sweep' do
    subject(:channel) { described_class.new(0, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil, disconnect: nil) }
    let(:sequencer) do
      instance_double(
        Ruby::Gbc::Apu::Sequencer,
        between_length_ticks?: false,
        before_envelope_tick?: false,
        before_sweep_tick?: false,
        dots_to_alignment: 0,
        delay: 4
      )
    end

    before do
      channel.write(described_class::LENGTH, 0b1100_0000, 0)
      channel.write(described_class::ENVELOPE, 0xF0, 0)
    end

    # From $400 to $500: from 4096 dots to 3072 in each step of the wave, and 8 more in the first.
    context 'when the new period fits' do
      before do
        channel.write(described_class::SWEEP, 0x12, 0)
        channel.write(described_class::CONTROL, 0x84, 0)
        channel.run(100)
        channel.tick_sweep(100)
      end

      it 'plays the next steps with it', :aggregate_failures do
        channel.run(4104 + (6 * 3072))

        expect(mixer).to have_received(:play).with(0, 15, 4104)
        expect(mixer).to have_received(:play).with(0, 0, 4104 + (6 * 3072))
      end
    end

    context 'when the new period is too high' do
      before do
        channel.write(described_class::SWEEP, 0x10, 0)
        channel.write(described_class::CONTROL, 0x84, 0)
        channel.tick_sweep(100)
        channel.run(102)
      end

      # The step is heard 4 dots after it comes, and the sum is seen 6 dots after the step.
      it 'ends the note 2 dots later', :aggregate_failures do
        expect(channel).not_to be_on
        expect(mixer).to have_received(:play).with(0, 0, 102)
      end
    end
  end
end

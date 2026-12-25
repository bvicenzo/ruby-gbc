# frozen_string_literal: true

# https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, trigger_sweep_calculation, and SameSuite's `channel_1_sweep*`.
# What is as in the second channel is in the spec of `Ruby::Gbc::Cgb::Sound::Pulse`.
RSpec.describe Ruby::Gbc::Cgb::Sound::SweptPulse do
  describe '#write' do
    subject(:channel) { described_class.new(0, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil, disconnect: nil) }
    let(:sequencer) do
      instance_double(
        Ruby::Gbc::Apu::Sequencer,
        between_length_ticks?: false,
        before_envelope_tick?: false,
        before_sweep_tick?: false,
        dots_to_alignment: 0
      )
    end

    # $555 and its half are $7FF, the highest period. On the DMG this ends the note.
    context 'when the sweep is written again after a sum with the highest period' do
      before do
        channel.write(described_class::ENVELOPE, 0xF0, 0)
        channel.write(described_class::SWEEP, 0x71, 0)
        channel.write(described_class::PERIOD_LOW, 0x55, 0)
        channel.write(described_class::CONTROL, 0x85, 0)
        channel.run(100)
        channel.write(described_class::SWEEP, 0x71, 100)
      end

      it { expect(channel).to be_on }
    end
  end

  # The first step of a period of $400 comes after 8 + 4096 dots, and the next after 4096. With $500 a step has 3072.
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
      channel.write(described_class::SWEEP, 0x12, 0)
      channel.write(described_class::CONTROL, 0x84, 0)
    end

    context 'when a step of the wave comes with it' do
      before do
        channel.run(4104)
        channel.tick_sweep(4104)
      end

      it 'gives the new period to that step' do
        channel.run(4104 + 3072)

        expect(mixer).to have_received(:play).with(0, 15, 4104 + 3072)
      end
    end

    context 'when a step of the wave came before it' do
      before do
        channel.run(4108)
        channel.tick_sweep(4108)
      end

      it 'lets that step end as it was', :aggregate_failures do
        channel.run(4104 + 4096)

        expect(mixer).not_to have_received(:play).with(0, 15, 4104 + 3072)
        expect(mixer).to have_received(:play).with(0, 15, 4104 + 4096)
      end
    end
  end
end

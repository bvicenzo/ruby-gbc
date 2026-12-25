# frozen_string_literal: true

# https://gbdev.io/pandocs/Audio_Registers.html#ff30ff3f--wave-pattern-ram and
# https://gbdev.io/pandocs/Audio_details.html#obscure-behavior. Blargg's `cgb_sound`, from `09` to `12`, judges them. What
# is as on the DMG is in the spec of `Ruby::Gbc::Apu::Wave`.
#
# With a period of $7FE a step lasts 4 dots, and the first lasts 6 more. The channel plays the second byte from the step 2
# to the step 3, which is from 14 dots after the note starts.
RSpec.describe Ruby::Gbc::Cgb::Sound::Wave do
  describe '#read_ram' do
    subject(:channel) { described_class.new(2, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil, disconnect: nil) }
    let(:sequencer) { instance_double(Ruby::Gbc::Apu::Sequencer, between_length_ticks?: false) }

    before { 16.times { |position| channel.write_ram(position, 0x10 + position, 0) } }

    context 'when no note plays' do
      it('gives the byte of the address') { expect(channel.read_ram(5, 0)).to eq(0x15) }
    end

    context 'when a note plays' do
      before do
        channel.write(described_class::CONVERTER, 0x80, 0)
        channel.write(described_class::PERIOD_LOW, 0xFE, 0)
        channel.write(described_class::CONTROL, 0x87, 0)
        channel.run(16)
      end

      it('gives the byte that the channel is playing') { expect(channel.read_ram(5, 16)).to eq(0x11) }
    end
  end

  describe '#write_ram' do
    subject(:channel) { described_class.new(2, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil, disconnect: nil) }
    let(:sequencer) { instance_double(Ruby::Gbc::Apu::Sequencer, between_length_ticks?: false) }

    before do
      16.times { |position| channel.write_ram(position, 0x10 + position, 0) }
      channel.write(described_class::CONVERTER, 0x80, 0)
      channel.write(described_class::PERIOD_LOW, 0xFE, 0)
      channel.write(described_class::CONTROL, 0x87, 0)
      channel.run(16)
    end

    it 'changes the byte that the channel is playing, during a note', :aggregate_failures do
      channel.write_ram(5, 0xAB, 16)
      channel.write(described_class::CONVERTER, 0x00, 16)

      expect([channel.read_ram(1, 16), channel.read_ram(5, 16)]).to eq([0xAB, 0x15])
    end
  end

  describe '#write' do
    subject(:channel) { described_class.new(2, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil, disconnect: nil) }
    let(:sequencer) { instance_double(Ruby::Gbc::Apu::Sequencer, between_length_ticks?: false) }

    # On the DMG it copies the byte 1 to the byte 0.
    context 'when a note starts 2 dots before another reads the second byte' do
      before do
        16.times { |position| channel.write_ram(position, 0x10 + position, 0) }
        channel.write(described_class::CONVERTER, 0x80, 0)
        channel.write(described_class::PERIOD_LOW, 0xFE, 0)
        channel.write(described_class::CONTROL, 0x87, 0)
        channel.run(12)
        channel.write(described_class::CONTROL, 0x87, 12)
        channel.write(described_class::CONVERTER, 0x00, 12)
      end

      it('leaves the wave as it was') { expect(channel.read_ram(0, 12)).to eq(0x10) }
    end
  end

  describe '#turn_off_power' do
    subject(:channel) { described_class.new(2, mixer:, sequencer:) }

    let(:mixer) { instance_double(Ruby::Gbc::Apu::Mixer, play: nil, disconnect: nil) }
    let(:sequencer) { instance_double(Ruby::Gbc::Apu::Sequencer, between_length_ticks?: false) }

    before do
      channel.write(described_class::LENGTH, 255, 0)
      channel.turn_off_power(0)
      channel.load_length(255)
    end

    it 'loses the length, and does not take another without power' do
      channel.write(described_class::CONVERTER, 0x80, 0)
      channel.write(described_class::CONTROL, 0xC0, 0)

      expect { channel.tick_length(100) }.not_to change(channel, :on?).from(true)
    end
  end
end

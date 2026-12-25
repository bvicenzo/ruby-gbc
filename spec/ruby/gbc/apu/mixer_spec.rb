# frozen_string_literal: true

# The facts are in https://gbdev.io/pandocs/Audio_details.html#dacs and
# https://gbdev.io/pandocs/Audio_Registers.html#global-control-registers.
RSpec.describe Ruby::Gbc::Apu::Mixer do
  describe '#play' do
    subject(:mixer) { described_class.new(buffer) }

    let(:buffer) { Ruby::Gbc::Apu::SampleBuffer.new(rate: 4096) }

    context 'when the channel goes to no side' do
      before { mixer.play(0, 15, 0) }

      it('is not heard') { expect(buffer.finish(1024)).to eq([0, 0]) }
    end

    context 'when the channel goes to the left, at the lowest volume' do
      before { mixer.pan(0b0001_0000, 0) }

      it('is heard there, and a digital 0 is the highest level') do
        mixer.play(0, 0, 0)

        expect(buffer.finish(1024)).to eq([15 * described_class::LOUDNESS, 0])
      end

      it('has the lowest level for a digital 15') do
        mixer.play(0, 15, 0)

        expect(buffer.finish(1024)).to eq([-15 * described_class::LOUDNESS, 0])
      end
    end

    context 'when the second channel goes to the right, at the highest volume' do
      before do
        mixer.pan(0b0000_0010, 0)
        mixer.amplify(0b0000_0111, 0)
        mixer.play(1, 0, 0)
      end

      it('is 8 times as loud') { expect(buffer.finish(1024)).to eq([0, 8 * 15 * described_class::LOUDNESS]) }
    end

    context 'when two channels go to the same side' do
      before do
        mixer.pan(0b0011_0000, 0)
        mixer.play(0, 0, 0)
        mixer.play(1, 5, 0)
      end

      it('adds them') { expect(buffer.finish(1024)).to eq([(15 + 5) * described_class::LOUDNESS, 0]) }
    end

    # The filter that comes after may double it, and that has to fit in 16 bits.
    context 'when all the channels are at the highest level and volume' do
      before do
        mixer.pan(0xFF, 0)
        mixer.amplify(0x77, 0)
        mixer.play(0, 0, 0)
        mixer.play(1, 0, 0)
        mixer.play(2, 0, 0)
        mixer.play(3, 0, 0)
      end

      it('fits, with little to spare') { expect(buffer.finish(1024)).to eq([16_320, 16_320]) }
    end
  end

  # https://gbdev.io/pandocs/Audio_details.html#audio-digital-outputs-cgb-only
  describe '#number_of' do
    subject(:mixer) { described_class.new(Ruby::Gbc::Apu::SampleBuffer.new) }

    context 'when the converter of the channel has no power' do
      before do
        mixer.play(1, 15, 0)
        mixer.disconnect(1, 0)
      end

      it { expect(mixer.number_of(1)).to eq(0) }
    end

    context 'when the channel plays' do
      before do
        mixer.play(1, 15, 0)
        mixer.play(2, 6, 0)
      end

      it('is what it plays') { expect([mixer.number_of(1), mixer.number_of(2)]).to eq([15, 6]) }
    end
  end

  describe '#connected?' do
    subject(:mixer) { described_class.new(Ruby::Gbc::Apu::SampleBuffer.new) }

    context 'when no channel has played' do
      it { expect(mixer).not_to be_connected }
    end

    context 'when a channel has played' do
      before do
        mixer.play(1, 0, 0)
        mixer.play(2, 15, 0)
        mixer.disconnect(1, 0)
      end

      it { expect(mixer).to be_connected }

      it 'is not, after every channel lost its power' do
        expect { mixer.disconnect(2, 0) }.to change(mixer, :connected?).to(false)
      end
    end
  end

  describe '#levels' do
    subject(:mixer) { described_class.new(Ruby::Gbc::Apu::SampleBuffer.new) }

    before do
      mixer.pan(0b0011_0001, 0)
      mixer.amplify(0b0001_0000, 0)
      mixer.play(0, 0, 0)
      mixer.play(1, 10, 0)
    end

    it 'adds the channels up in each side' do
      expect(mixer.levels).to eq([2 * (15 - 5) * described_class::LOUDNESS, 15 * described_class::LOUDNESS])
    end
  end

  describe '#disconnect' do
    subject(:mixer) { described_class.new(buffer) }

    let(:buffer) { Ruby::Gbc::Apu::SampleBuffer.new(rate: 4096) }

    before do
      mixer.pan(0xFF, 0)
      mixer.play(0, 0, 0)
      mixer.disconnect(0, 1024)
    end

    it('takes the channel to the middle, which is silence') do
      expect(buffer.finish(2048)).to eq([15 * described_class::LOUDNESS, 15 * described_class::LOUDNESS, 0, 0])
    end
  end

  describe '#pan' do
    subject(:mixer) { described_class.new(buffer) }

    let(:buffer) { Ruby::Gbc::Apu::SampleBuffer.new(rate: 4096) }

    before do
      mixer.pan(0b0001_0000, 0)
      mixer.play(0, 0, 0)
      mixer.pan(0b0000_0001, 1024)
    end

    it('moves what sounds from one side to the other') do
      expect(buffer.finish(2048)).to eq([15 * described_class::LOUDNESS, 0, 0, 15 * described_class::LOUDNESS])
    end
  end

  describe '#amplify' do
    subject(:mixer) { described_class.new(buffer) }

    let(:buffer) { Ruby::Gbc::Apu::SampleBuffer.new(rate: 4096) }

    before do
      mixer.pan(0b0001_0001, 0)
      mixer.play(0, 0, 0)
      mixer.amplify(0b0001_0010, 1024)
    end

    it('changes how loud each side is') do
      expect(buffer.finish(2048).last(2)).to eq([2, 3].map { |volume| volume * 15 * described_class::LOUDNESS })
    end
  end
end

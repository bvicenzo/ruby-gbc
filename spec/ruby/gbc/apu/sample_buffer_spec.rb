# frozen_string_literal: true

RSpec.describe Ruby::Gbc::Apu::SampleBuffer do
  describe '#finish' do
    # 1024 dots for each sample.
    subject(:buffer) { described_class.new(rate: 4096) }

    context 'when nothing changed' do
      it('is silence') { expect(buffer.finish(2048)).to eq([0, 0, 0, 0]) }
    end

    context 'when the last sample is not whole' do
      before { buffer.change(0, 64, 128) }

      it 'keeps it for the next time', :aggregate_failures do
        expect(buffer.finish(1023)).to eq([])
        expect(buffer.finish(1024)).to eq([64, 128])
      end
    end

    context 'when a level changes in the middle of a sample' do
      before do
        buffer.change(0, 64, -64)
        buffer.change(1024 + 256, 64, 0)
      end

      it('gives the mean of that sample, and the new level after it') do
        expect(buffer.finish(3072)).to eq([64, -64, 112, -64, 128, -64])
      end
    end

    context 'when a level goes up and down within a sample' do
      before do
        buffer.change(0, 64, 64)
        buffer.change(512, -64, -64)
      end

      it('gives the share of the time that it was up') { expect(buffer.finish(2048)).to eq([32, 32, 0, 0]) }
    end

    context 'when a level changes in the sample that is left for later' do
      before do
        buffer.change(1024 + 512, 64, 0)
        buffer.finish(1024 + 768)
      end

      it('does not lose it') { expect(buffer.finish(3072)).to eq([32, 0, 64, 0]) }
    end
  end

  describe '#make_room' do
    subject(:buffer) { described_class.new(rate: 4096) }

    before { buffer.change(0, 64, 64) }

    context 'when the samples up to a time fit' do
      before { buffer.make_room(described_class::CAPACITY * 1024) }

      it('keeps them') { expect(buffer.finish(1024)).to eq([64, 64]) }
    end

    # Such as when a test takes the console step by step, and listens to nothing.
    context 'when they do not fit' do
      before { buffer.make_room((described_class::CAPACITY + 1) * 1024) }

      it 'forgets those that nobody took, but not the level' do
        expect(buffer.finish((described_class::CAPACITY + 2) * 1024)).to eq([64, 64])
      end
    end
  end
end

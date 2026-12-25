# frozen_string_literal: true

RSpec.describe Ruby::Gbc::Apu::Output do
  describe '#finish' do
    subject(:output) { described_class.new }

    let(:highest) { 15 * Ruby::Gbc::Apu::Mixer::LOUDNESS }

    before { output.mixer.pan(0b0001_0001, 0) }

    context 'when no converter has power' do
      it('is silent') { expect(output.finish(1000)).to eq(Array.new(2 * 11, 0)) }
    end

    context 'when a converter has power' do
      before do
        output.mixer.play(0, 0, 0)
        output.follow_converters(0)
      end

      it 'has the level of the channel, which the filter takes to the middle', :aggregate_failures do
        expect(output.finish(100_000).first(2)).to eq([highest, highest])
        expect(output.finish(200_000).last(2)).to eq([0, 0])
      end

      it('has the samples only once') { expect { output.finish(1000) }.to change { output.finish(1000) }.to([]) }
    end

    context 'when it rested before' do
      before do
        output.mixer.play(0, 0, 0)
        output.follow_converters(0)
        output.rest
      end

      it('is silent from the start') { expect(output.finish(1000).uniq).to eq([0]) }
    end

    # Such as when a program does it for long, and nobody listens.
    context 'when the converters go on and off for longer than two frames' do
      before do
        20.times do |turn|
          output.mixer.play(0, 0, turn * 20_000)
          output.follow_converters(turn * 20_000)
          output.mixer.disconnect(0, (turn * 20_000) + 10_000)
          output.follow_converters((turn * 20_000) + 10_000)
        end
      end

      it('forgets the oldest samples') { expect(output.finish(400_000).size).to be < 2 * 2 * 2048 }
    end
  end
end

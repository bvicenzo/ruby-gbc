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

    # In the middle of a sample: each one lasts 87.38 dots. The level is what the filter made the middle, so nothing
    # changes for who listens. The sum of two parts of a sample may be rounded to 1 less.
    context 'when the only converter loses its power after a long rest' do
      before do
        output.mixer.play(0, 0, 0)
        output.follow_converters(0)
        output.rest
        output.mixer.disconnect(0, 1100)
        output.follow_converters(1100)
      end

      context 'and never has it again' do
        it('is silent') { expect(output.finish(4000).minmax).to eq([0, 0]) }
      end

      context 'and has it again' do
        before do
          output.mixer.play(0, 0, 2500)
          output.follow_converters(2500)
        end

        it('is silent all the same') { expect(output.finish(4000).minmax).to eq([-1, 0]) }
      end

      context 'and has it again within the same sample' do
        before do
          output.mixer.play(0, 0, 1120)
          output.follow_converters(1120)
        end

        it('is silent all the same') { expect(output.finish(4000).minmax).to eq([0, 0]) }
      end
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

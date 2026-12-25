# frozen_string_literal: true

require_relative '../../../bench/frame_benchmark'

RSpec.describe FrameBenchmark::Measurement do
  describe '#frames_per_second' do
    subject(:measurement) do
      described_class.new(
        workload: 'a-game',
        configuration: 'yjit',
        revision: 'now',
        frame_seconds: [0.1, 0.3],
        digest: 'ab',
        sound_digest: 'ef'
      )
    end

    it('counts all the frames over all their time') { expect(measurement.frames_per_second).to be_within(0.001).of(5) }
  end

  describe '#slow_frame' do
    subject(:measurement) do
      described_class.new(
        workload: 'a-game',
        configuration: 'yjit',
        revision: 'now',
        frame_seconds: (1..200).to_a,
        digest: 'ab',
        sound_digest: 'ef'
      )
    end

    it('is the time that 99% of the frames take at most') { expect(measurement.slow_frame).to eq(198) }
  end

  describe '.from_json' do
    subject(:measurement) do
      described_class.new(
        workload: 'a-game',
        configuration: 'yjit',
        revision: 'now',
        frame_seconds: [0.5],
        digest: 'ab',
        sound_digest: 'ef'
      )
    end

    it('gives back what to_json wrote') { expect(described_class.from_json(measurement.to_json)).to eq(measurement) }
  end
end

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
        jit_frame_seconds: [0.02],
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
        jit_frame_seconds: [0.02],
        digest: 'ab',
        sound_digest: 'ef'
      )
    end

    it('is the time that 99% of the frames take at most') { expect(measurement.slow_frame).to eq(198) }
  end

  describe '#slowest_jit_frame' do
    subject(:measurement) do
      described_class.new(
        workload: 'a-game',
        configuration: 'yjit',
        revision: 'now',
        frame_seconds: [0.01],
        jit_frame_seconds: [0.02, 0.05, 0.01],
        digest: 'ab',
        sound_digest: 'ef'
      )
    end

    it('is the longest since the JIT started') { expect(measurement.slowest_jit_frame).to eq(0.05) }
  end

  describe '#frames_beyond_sound' do
    subject(:measurement) do
      described_class.new(
        workload: 'a-game',
        configuration: 'yjit',
        revision: 'now',
        frame_seconds: [0.5],
        jit_frame_seconds:,
        digest: 'ab',
        sound_digest: 'ef'
      )
    end

    # Two chunks of 804 samples, 48 000 a second, last 33.5 thousandths (docs/benchmarks.md, "The pace of the sound
    # card").
    context 'when a frame takes less than the sound in store' do
      let(:jit_frame_seconds) { [0.0334] }

      it('is none') { expect(measurement.frames_beyond_sound).to eq(0) }
    end

    context 'when a frame takes as much as the sound in store' do
      let(:jit_frame_seconds) { [0.0335] }

      it('is none') { expect(measurement.frames_beyond_sound).to eq(0) }
    end

    context 'when frames take more than the sound in store' do
      let(:jit_frame_seconds) { [0.0336, 0.01, 0.1] }

      it('is how many') { expect(measurement.frames_beyond_sound).to eq(2) }
    end
  end

  describe '.from_json' do
    subject(:measurement) do
      described_class.new(
        workload: 'a-game',
        configuration: 'yjit',
        revision: 'now',
        frame_seconds: [0.5],
        jit_frame_seconds: [0.02],
        digest: 'ab',
        sound_digest: 'ef'
      )
    end

    it('gives back what to_json wrote') { expect(described_class.from_json(measurement.to_json)).to eq(measurement) }
  end
end

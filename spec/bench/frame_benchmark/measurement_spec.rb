# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/sound_pacing'
require_relative '../../../bench/frame_benchmark'

RSpec.describe FrameBenchmark::Measurement do
  describe 'SOUND_IN_STORE' do
    it 'is as long as what waits for the sound card in a window' do
      expect(described_class::SOUND_IN_STORE).to eq(Ruby::Gbc::Frontends::SoundPacing::STREAM_DURATION)
    end
  end

  describe '#frames_per_second' do
    subject(:measurement) do
      described_class.new(
        workload: 'a-game',
        configuration: 'yjit',
        revision: 'now',
        frame_seconds: [0.1, 0.3],
        run_seconds: [0.02],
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
        run_seconds: [0.02],
        digest: 'ab',
        sound_digest: 'ef'
      )
    end

    it('is the time that 99% of the frames take at most') { expect(measurement.slow_frame).to eq(198) }
  end

  describe '#slowest_frame' do
    subject(:measurement) do
      described_class.new(
        workload: 'a-game',
        configuration: 'yjit',
        revision: 'now',
        frame_seconds: [0.01],
        run_seconds: [0.02, 0.05, 0.01],
        digest: 'ab',
        sound_digest: 'ef'
      )
    end

    it('is the longest of the whole run') { expect(measurement.slowest_frame).to eq(0.05) }
  end

  # A chunk of the sound has 804 samples, 48 000 a second: 16.75 thousandths of a second. A frame makes one, and two fit
  # in what waits for the sound card (docs/benchmarks.md, "The pace of the sound card").
  describe '#gaps_in_sound' do
    subject(:measurement) do
      described_class.new(
        workload: 'a-game',
        configuration: 'yjit',
        revision: 'now',
        frame_seconds: [0.5],
        run_seconds:,
        digest: 'ab',
        sound_digest: 'ef'
      )
    end

    context 'when only the first frame is slow, before there is any sound' do
      let(:run_seconds) { [0.1, 0.001] }

      it('has none') { expect(measurement.gaps_in_sound).to eq(0) }
    end

    context 'when the second frame is slow' do
      context 'but it takes as much as the chunk of the first' do
        let(:run_seconds) { [0.001, 0.01675] }

        it('has none') { expect(measurement.gaps_in_sound).to eq(0) }
      end

      context 'and it takes more' do
        let(:run_seconds) { [0.001, 0.0168] }

        it('has one') { expect(measurement.gaps_in_sound).to eq(1) }
      end
    end

    context 'when a frame is slow after many that are fast' do
      context 'but it takes as much as two chunks' do
        let(:run_seconds) { [0.001, 0.001, 0.001, 0.001, 0.0335] }

        it('has none') { expect(measurement.gaps_in_sound).to eq(0) }
      end

      context 'and it takes more' do
        let(:run_seconds) { [0.001, 0.001, 0.001, 0.001, 0.0336] }

        it('has one') { expect(measurement.gaps_in_sound).to eq(1) }
      end
    end

    context 'when two slow frames come one after the other, each shorter than two chunks' do
      let(:run_seconds) { [0.001, 0.001, 0.001, 0.03, 0.03, 0.001] }

      it('has one, at the second') { expect(measurement.gaps_in_sound).to eq(1) }
    end
  end

  describe '.from_json' do
    subject(:measurement) do
      described_class.new(
        workload: 'a-game',
        configuration: 'yjit',
        revision: 'now',
        frame_seconds: [0.5],
        run_seconds: [0.02],
        digest: 'ab',
        sound_digest: 'ef'
      )
    end

    it('gives back what to_json wrote') { expect(described_class.from_json(measurement.to_json)).to eq(measurement) }
  end
end

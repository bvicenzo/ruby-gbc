# frozen_string_literal: true

require_relative '../../../bench/frame_benchmark'

RSpec.describe FrameBenchmark::Rounds do
  describe '#measurements' do
    subject(:rounds) { described_class.new(workloads:, configurations: %w[yjit zjit], revisions:, count: 2, process:) }

    let(:workloads) do
      [FrameBenchmark::Workload.new(name: 'a-game', rom: 'a.gb', warm_up_frames: 1, measured_frames: 1)]
    end
    let(:revisions) { [FrameBenchmark::Revision.new(name: 'before', root: '/a'), FrameBenchmark::Revision.current] }
    let(:process) { instance_double(FrameBenchmark::MeasuringProcess) }

    context 'when the same code drew other pictures' do
      before do
        with_yjit = FrameBenchmark::Measurement.new(
          workload: 'a-game',
          configuration: 'yjit',
          revision: 'now',
          frame_seconds: [1.0],
          jit_frame_seconds: [0.02],
          digest: 'ab',
          sound_digest: 'ef'
        )
        allow(process).to receive(:measure).and_return(with_yjit, with_yjit.with(configuration: 'zjit', digest: 'cd'))
      end

      it 'raises OtherOutput, with who drew them' do
        expect { rounds.measurements }.to raise_error(
          FrameBenchmark::OtherOutput,
          'a-game did not always draw the same pictures (now): ab with yjit, and cd with zjit'
        )
      end
    end

    context 'when the same code made another sound' do
      before do
        with_yjit = FrameBenchmark::Measurement.new(
          workload: 'a-game',
          configuration: 'yjit',
          revision: 'now',
          frame_seconds: [1.0],
          jit_frame_seconds: [0.02],
          digest: 'ab',
          sound_digest: 'ef'
        )
        allow(process)
          .to receive(:measure).and_return(with_yjit, with_yjit.with(configuration: 'zjit', sound_digest: 'cd'))
      end

      it 'raises OtherOutput, with who made it' do
        expect { rounds.measurements }.to raise_error(
          FrameBenchmark::OtherOutput,
          'a-game did not always make the same sound (now): ef with yjit, and cd with zjit'
        )
      end
    end

    context 'when each code always gave the same' do
      before do
        allow(process).to receive(:measure) do |workload, configuration, revision|
          FrameBenchmark::Measurement.new(
            workload: workload.name,
            configuration:,
            revision: revision.name,
            frame_seconds: [1.0],
            jit_frame_seconds: [0.02],
            digest: "that of #{revision.name}",
            sound_digest: "the other of #{revision.name}"
          )
        end
      end

      it 'gives one list for each round, and every second one visits the revisions the other way' do
        visited = rounds.measurements.map { |round| round.map { "#{it.configuration} #{it.revision}" } }

        expect(visited).to eq(
          [
            ['yjit before', 'yjit now', 'zjit before', 'zjit now'],
            ['yjit now', 'yjit before', 'zjit now', 'zjit before']
          ]
        )
      end
    end
  end
end

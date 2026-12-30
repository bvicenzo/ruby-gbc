# frozen_string_literal: true

require_relative '../../../bench/frame_benchmark'

RSpec.describe FrameBenchmark::Report do
  describe '#to_markdown' do
    subject(:report) { described_class.new(rounds, title: 'Frames', conditions: 'Ruby on a machine') }

    # 119.46 frames a second in the first round, and 107.51 in the second.
    let(:rounds) do
      [[0.0083711, [0.04, 0.02]], [0.0093012, [0.05, 0.06]]].map do |seconds, jit_frame_seconds|
        [
          FrameBenchmark::Measurement.new(
            workload: 'a-game',
            configuration: 'yjit',
            revision: 'now',
            frame_seconds: [seconds, seconds],
            jit_frame_seconds:,
            digest: 'abcdef0123456789',
            sound_digest: '0123456789abcdef'
          )
        ]
      end
    end

    it 'has the speed, how much of the real console that is, the slow frames and the start of the digests' do
      expect(report.to_markdown).to eq(<<~MARKDOWN)
        ### Frames

        Ruby on a machine

        | Workload | Configuration | Frames a second | Real time | Spread | 99% of the frames within | Slowest with the JIT | Beyond the sound | Pictures | Sound |
        |---|---|---:|---:|---:|---:|---:|---:|---|---|
        | a-game | yjit | 113.5 | 190% | 5.3% | 8.8 ms | 50.0 ms | 1.5 | `abcdef012345` | `0123456789ab` |
      MARKDOWN
    end
  end
end

# frozen_string_literal: true

require_relative '../../../bench/frame_benchmark'

RSpec.describe FrameBenchmark::Report do
  describe '#to_markdown' do
    subject(:report) { described_class.new(rounds, title: 'Frames', conditions: 'Ruby on a machine') }

    # 119.46 frames a second in the first round, and 107.51 in the second.
    let(:rounds) do
      [0.0083711, 0.0093012].map do |seconds|
        [
          FrameBenchmark::Measurement.new(
            workload: 'a-game',
            configuration: 'yjit',
            revision: 'now',
            frame_seconds: [seconds, seconds],
            digest: 'abcdef0123456789'
          )
        ]
      end
    end

    it 'has the speed, how much of the real console that is, the slowest frames and the start of the digest' do
      expect(report.to_markdown).to eq(<<~MARKDOWN)
        ### Frames

        Ruby on a machine

        | Workload | Configuration | Frames a second | Real time | Spread | 99% of the frames within | Digest |
        |---|---|---:|---:|---:|---:|---|
        | a-game | yjit | 113.5 | 190% | 5.3% | 8.8 ms | `abcdef012345` |
      MARKDOWN
    end
  end
end

# frozen_string_literal: true

require_relative '../../../bench/frame_benchmark'

RSpec.describe FrameBenchmark::ComparisonReport do
  describe '#to_markdown' do
    subject(:report) { described_class.new(rounds, title: 'Before and after', conditions: 'Ruby on a machine') }

    context 'when the pictures are the same' do
      # Seconds a frame before and now, in each round.
      let(:rounds) do
        [[0.010, 0.008], [0.010, 0.010], [0.020, 0.010]].map do |before_seconds, now_seconds|
          before = FrameBenchmark::Measurement.new(
            workload: 'a-game',
            configuration: 'yjit',
            revision: 'before',
            frame_seconds: [before_seconds],
            digest: 'ab'
          )
          [before.with(revision: 'now', frame_seconds: [now_seconds]), before]
        end
      end

      it 'compares the two of each round, and gives the median and each round' do
        expect(report.to_markdown).to eq(<<~MARKDOWN)
          ### Before and after

          Ruby on a machine

          | Workload | Configuration | Frames a second | 99% of the frames within | Change | By round | Pictures |
          |---|---|---:|---:|---:|---|---|
          | a-game | yjit | 100.0 → 100.0 | 10.0 → 10.0 ms | +25.0% | +25.0%, +0.0%, +100.0% | the same |
        MARKDOWN
      end
    end

    context 'when the pictures are others' do
      let(:rounds) do
        before = FrameBenchmark::Measurement
          .new(workload: 'a-game', configuration: 'yjit', revision: 'before', frame_seconds: [1.0], digest: 'ab')
        [[before, before.with(revision: 'now', digest: 'cd')]]
      end

      it('says so') { expect(report.to_markdown.lines.last).to end_with("| +0.0% | +0.0% | **others** |\n") }
    end
  end
end

# frozen_string_literal: true

require_relative '../../../bench/cpu_benchmark'

RSpec.describe CpuBenchmark::Report do
  describe '#to_markdown' do
    subject(:report) { described_class.new(rounds, title: 'CPU', conditions: 'Ruby on a machine') }

    context 'when there is only the baseline' do
      let(:rounds) do
        [
          [
            CpuBenchmark::Measurement
              .new(configuration: 'yjit', variant: 'baseline', machine_cycles: 1, speeds: [2.097152, 1.8874368])
          ]
        ]
      end

      it 'has the speed, how much of the real console that is, and how far the runs were from the median' do
        expect(report.to_markdown).to eq(<<~MARKDOWN)
          ### CPU

          Ruby on a machine

          | Configuration | Variant | Million machine cycles a second | Real time | Spread | Change | By round |
          |---|---|---:|---:|---:|---:|---|
          | yjit | baseline | 1.99 | 190% | 5.3% |  |  |
        MARKDOWN
      end
    end

    context 'when a variant was measured in several rounds' do
      let(:rounds) do
        [[1.0, 1.1], [2.0, 1.8], [1.0, 1.5]].map do |baseline_speed, variant_speed|
          [
            CpuBenchmark::Measurement
              .new(configuration: 'yjit', variant: 'faster', machine_cycles: 1, speeds: [variant_speed]),
            CpuBenchmark::Measurement
              .new(configuration: 'yjit', variant: 'baseline', machine_cycles: 1, speeds: [baseline_speed])
          ]
        end
      end

      it 'compares it with the baseline of the same round, and gives the median and each round' do
        expect(report.to_markdown.lines.last(2)).to eq(
          [
            "| yjit | baseline | 1.00 | 95% | 100.0% |  |  |\n",
            "| yjit | faster | 1.50 | 143% | 26.7% | +10.0% | +10.0%, -10.0%, +50.0% |\n"
          ]
        )
      end
    end
  end
end

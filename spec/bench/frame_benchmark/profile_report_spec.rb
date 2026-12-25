# frozen_string_literal: true

require_relative '../../../bench/frame_benchmark'

RSpec.describe FrameBenchmark::ProfileReport do
  describe '#to_markdown' do
    subject(:report) { described_class.new(samples, title: 'a-game', conditions: 'Ruby on a machine') }

    let(:samples) do
      [
        FrameBenchmark::ProfileSample.new(component: 'bus', code: 'Bus#read', weight: 30),
        FrameBenchmark::ProfileSample.new(component: 'ppu', code: 'Integer#+', weight: 45),
        FrameBenchmark::ProfileSample.new(component: 'bus', code: 'Integer#+', weight: 25)
      ]
    end

    before { stub_const("#{described_class}::SHOWN_METHODS", 2) }

    it 'has the share of each component, and that of the methods that take the most' do
      expect(report.to_markdown).to eq(<<~MARKDOWN)
        ### a-game

        Ruby on a machine

        | Component | Share |
        |---|---:|
        | bus | 55.0% |
        | ppu | 45.0% |

        | Method | Component | Share |
        |---|---|---:|
        | `Integer#+` | ppu | 45.0% |
        | `Bus#read` | bus | 30.0% |
      MARKDOWN
    end
  end
end

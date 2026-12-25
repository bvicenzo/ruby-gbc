# frozen_string_literal: true

require_relative '../../../bench/cpu_benchmark'

RSpec.describe CpuBenchmark::MeasuringProcess do
  describe '#measure' do
    subject(:measuring_process) { described_class.new(runs: 3, process:) }

    let(:process) { instance_double(BenchmarkTools::RubyProcess) }

    before do
      allow(process).to receive(:last_line).with('yjit', 'bits_helpers', '3').and_return(<<~JSON)
        {"configuration":"yjit","variant":"bits_helpers","machine_cycles":9,"speeds":[1.0]}
      JSON
    end

    it 'gives what the process measured, after telling it what to measure and how many times' do
      expect(measuring_process.measure('yjit', 'bits_helpers')).to have_attributes(
        configuration: 'yjit',
        variant: 'bits_helpers',
        machine_cycles: 9,
        speeds: [1.0]
      )
    end
  end
end

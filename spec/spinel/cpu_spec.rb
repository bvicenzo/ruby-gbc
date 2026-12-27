# frozen_string_literal: true

require_relative '../../bench/cpu_benchmark'

RSpec.describe 'spinel/cpu.rb', type: :system do
  describe 'its last line' do
    let(:process) { BenchmarkTools::RubyProcess.new(File.expand_path('../../spinel/cpu.rb', __dir__)) }

    context 'when the CPU is right', :slow, test_rom: 'blargg/cpu_instrs/individual/01-special.gb' do
      it 'is a measurement, after all the ROMs of Blargg, with the machine cycles that bench/cpu.rb gets' do
        expected = CpuBenchmark::MeasuringProcess.new(runs: 1).measure('yjit', 'baseline')

        expect(CpuBenchmark::MeasuringProcess.new(runs: 1, process:).measure('yjit', 'baseline'))
          .to have_attributes(configuration: 'yjit', variant: 'baseline', machine_cycles: expected.machine_cycles)
      end
    end
  end
end

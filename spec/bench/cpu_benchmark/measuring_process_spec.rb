# frozen_string_literal: true

require 'tempfile'
require_relative '../../../bench/cpu_benchmark'

RSpec.describe CpuBenchmark::MeasuringProcess do
  describe '#measure' do
    subject(:process) { described_class.new(runs: 3, script: script.path) }

    let(:script) { Tempfile.create.tap { |file| file.write(program) && file.flush } }

    after { File.delete(script.path) }

    context 'when the process fails' do
      let(:program) { 'exit 1' }

      it 'raises FailedRun' do
        expect { process.measure('interpreter', 'baseline') }
          .to raise_error(CpuBenchmark::FailedRun, 'the benchmark failed for baseline, with interpreter')
      end
    end

    context 'when the process measures' do
      let(:program) do
        <<~RUBY
          puts 'something else that the program says'
          puts %({"configuration":"\#{ARGV[0]}","variant":"\#{ARGV[1]}","machine_cycles":\#{ARGV[2]},"speeds":[1.0]})
        RUBY
      end

      it 'gives its last line, after telling it what to measure, and how many times' do
        expect(process.measure('interpreter', 'bits_helpers'))
          .to have_attributes(configuration: 'interpreter', variant: 'bits_helpers', machine_cycles: 3)
      end
    end
  end
end

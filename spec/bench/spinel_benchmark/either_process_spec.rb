# frozen_string_literal: true

require_relative '../../../bench/spinel_benchmark'

RSpec.describe SpinelBenchmark::EitherProcess do
  describe '#prepare' do
    subject(:process) { described_class.new(ruby:, compiled:) }

    let(:ruby) { instance_double(BenchmarkTools::RubyProcess) }
    let(:compiled) { instance_double(SpinelBenchmark::CompiledProcess, prepare: nil) }

    it 'compiles for the configurations of Spinel, and has nothing to do for those of Ruby', :aggregate_failures do
      process.prepare(['yjit', 'spinel', 'spinel with types'])

      expect(compiled).to have_received(:prepare).with('spinel').ordered
      expect(compiled).to have_received(:prepare).with('spinel with types').ordered
      expect(compiled).to have_received(:prepare).twice
    end
  end

  describe '#last_line' do
    subject(:process) { described_class.new(ruby:, compiled:) }

    let(:ruby) { instance_double(BenchmarkTools::RubyProcess, last_line: 'from Ruby') }
    let(:compiled) { instance_double(SpinelBenchmark::CompiledProcess, last_line: 'from Spinel') }

    context 'when the configuration is one of Spinel' do
      it 'asks the compiled program, and not Ruby', :aggregate_failures do
        expect(process.last_line('spinel with types', 'fairylake')).to eq('from Spinel')
        expect(compiled).to have_received(:last_line).with('spinel with types', 'fairylake')
        expect(ruby).not_to have_received(:last_line)
      end
    end

    context 'when the configuration is one of Ruby' do
      it 'asks Ruby, and compiles nothing', :aggregate_failures do
        expect(process.last_line('yjit', 'fairylake')).to eq('from Ruby')
        expect(ruby).to have_received(:last_line).with('yjit', 'fairylake')
        expect(compiled).not_to have_received(:last_line)
      end
    end
  end
end

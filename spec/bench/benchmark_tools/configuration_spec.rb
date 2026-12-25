# frozen_string_literal: true

require_relative '../../../bench/benchmark_tools'

RSpec.describe BenchmarkTools::Configuration do
  describe '.flags' do
    context 'when there is no configuration with the name' do
      it 'raises UnknownConfiguration, with the names that there are' do
        expect { described_class.flags('turbo') }.to raise_error(
          BenchmarkTools::UnknownConfiguration,
          'there is no configuration "turbo"; there are interpreter, yjit, zjit, yjit at start, zjit at start'
        )
      end
    end

    context 'when the JIT starts with Ruby' do
      it { expect(described_class.flags('yjit at start')).to eq(['--yjit']) }
    end

    context 'when the JIT starts later' do
      it { expect(described_class.flags('yjit')).to eq([]) }
    end
  end

  describe '.start_jit' do
    before do
      allow(RubyVM::YJIT).to receive_messages(enable: true, enabled?: yjit_enabled)
      allow(RubyVM::ZJIT).to receive_messages(enable: true, enabled?: false)
    end

    context 'when the configuration has no JIT' do
      context 'but there is one running' do
        let(:yjit_enabled) { true }

        it 'raises FailedRun' do
          expect { described_class.start_jit('interpreter') }
            .to raise_error(BenchmarkTools::FailedRun, 'asked for interpreter, and Ruby runs with yjit')
        end
      end

      context 'and there is none running' do
        let(:yjit_enabled) { false }

        it 'starts none', :aggregate_failures do
          described_class.start_jit('interpreter')

          expect(RubyVM::YJIT).not_to have_received(:enable)
          expect(RubyVM::ZJIT).not_to have_received(:enable)
        end
      end
    end

    context 'when the configuration starts the JIT with Ruby' do
      let(:yjit_enabled) { true }

      it 'leaves it as it is' do
        described_class.start_jit('yjit at start')

        expect(RubyVM::YJIT).not_to have_received(:enable)
      end
    end

    context 'when this Ruby was built without the JIT' do
      let(:yjit_enabled) { false }

      before { hide_const('RubyVM::ZJIT') }

      it 'raises FailedRun' do
        expect { described_class.start_jit('zjit') }
          .to raise_error(BenchmarkTools::FailedRun, 'asked for zjit, and Ruby runs with no JIT')
      end
    end

    context 'when the configuration starts the JIT later' do
      context 'but it does not start' do
        let(:yjit_enabled) { false }

        it 'raises FailedRun' do
          expect { described_class.start_jit('zjit') }
            .to raise_error(BenchmarkTools::FailedRun, 'asked for zjit, and Ruby runs with no JIT')
        end
      end

      context 'and it starts' do
        let(:yjit_enabled) { true }

        it 'has started it' do
          described_class.start_jit('yjit')

          expect(RubyVM::YJIT).to have_received(:enable)
        end
      end
    end
  end
end

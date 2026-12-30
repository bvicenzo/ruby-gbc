# frozen_string_literal: true

require 'ruby/gbc/frontends/jit'
require_relative '../../../bench/benchmark_tools'

RSpec.describe BenchmarkTools::Configuration do
  describe 'TARGET' do
    it('is the JIT that a game prefers') { expect(described_class::TARGET).to eq(Ruby::Gbc::Frontends::Jit::PREFERRED.first) }
  end

  describe '.flags' do
    context 'when there is no configuration with the name' do
      it 'raises UnknownConfiguration, with the names that there are' do
        unknown_name_message = 'there is no configuration "turbo"; there are interpreter, yjit, zjit, ' \
                               'zjit with 50 profiles, yjit at start, zjit at start'

        expect { described_class.flags('turbo') }
          .to raise_error(BenchmarkTools::UnknownConfiguration, unknown_name_message)
      end
    end

    context 'when the JIT starts with Ruby' do
      it { expect(described_class.flags('yjit at start')).to eq(['--yjit']) }
    end

    context 'when the JIT starts later' do
      context 'and it takes no option' do
        it { expect(described_class.flags('yjit')).to eq([]) }
      end

      context 'and it takes an option, which Ruby reads only when it starts' do
        it 'gives the option and leaves the JIT off' do
          expect(described_class.flags('zjit with 50 profiles')).to eq(%w[--zjit-disable --zjit-num-profiles=50])
        end
      end
    end
  end

  describe '.interpreted_frames' do
    context 'when the configuration has no JIT' do
      it { expect(described_class.interpreted_frames('interpreter')).to eq(0) }
    end

    context 'when the configuration has one' do
      it('is that of a game with the JIT', :aggregate_failures) do
        expect(described_class.interpreted_frames('yjit')).to eq(60)
        expect(described_class.interpreted_frames('zjit with 50 profiles')).to eq(0)
      end
    end
  end

  describe '.allow_compiling' do
    before do
      allow(RubyVM::YJIT).to receive_messages(enabled?: false, 'max_compile_time_ns=': nil)
      allow(RubyVM::ZJIT)
        .to receive_messages(enabled?: zjit_enabled, total_compile_time_ns: 0, 'max_compile_time_ns=': nil)
    end

    context 'when the program was compiled by Spinel, which has no JIT' do
      let(:zjit_enabled) { false }

      before do
        stub_const('RUBY_ENGINE', 'spinel')
        allow(Ruby::Gbc::Frontends::Jit).to receive(:default)
      end

      it 'does not look for one' do
        described_class.allow_compiling

        expect(Ruby::Gbc::Frontends::Jit).not_to have_received(:default)
      end
    end

    context 'when no JIT is on' do
      let(:zjit_enabled) { false }

      it 'does nothing', :aggregate_failures do
        described_class.allow_compiling

        expect(RubyVM::YJIT).not_to have_received(:max_compile_time_ns=)
        expect(RubyVM::ZJIT).not_to have_received(:max_compile_time_ns=)
      end
    end

    context 'when one is on' do
      let(:zjit_enabled) { true }

      it 'gives it the allowance of a game' do
        described_class.allow_compiling

        expect(RubyVM::ZJIT)
          .to have_received(:max_compile_time_ns=).with(Ruby::Gbc::Frontends::Jit::COMPILE_TIME_IN_A_FRAME)
      end
    end
  end

  describe '.start_jit' do
    before do
      allow(RubyVM::YJIT).to receive_messages(enable: true, enabled?: yjit_enabled)
      allow(RubyVM::ZJIT).to receive_messages(enable: true, enabled?: false)
    end

    context 'when the program was compiled by Spinel, which has no JIT to start' do
      let(:yjit_enabled) { false }

      before { stub_const('RUBY_ENGINE', 'spinel') }

      it 'starts none, and knows nothing of the names of its configurations', :aggregate_failures do
        expect { described_class.start_jit('spinel with types') }.not_to raise_error
        expect(RubyVM::YJIT).not_to have_received(:enable)
        expect(RubyVM::ZJIT).not_to have_received(:enable)
      end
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
      context 'but it is not running' do
        let(:yjit_enabled) { false }

        it 'raises FailedRun, and does not start it late', :aggregate_failures do
          expect { described_class.start_jit('yjit at start') }
            .to raise_error(BenchmarkTools::FailedRun, 'asked for yjit at start, and Ruby runs with no JIT')
          expect(RubyVM::YJIT).not_to have_received(:enable)
        end
      end

      context 'and it is running' do
        let(:yjit_enabled) { true }

        it 'leaves it as it is' do
          described_class.start_jit('yjit at start')

          expect(RubyVM::YJIT).not_to have_received(:enable)
        end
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
        context 'and it takes no option' do
          let(:yjit_enabled) { true }

          it 'has started it' do
            described_class.start_jit('yjit')

            expect(RubyVM::YJIT).to have_received(:enable)
          end
        end

        context 'and it takes an option' do
          let(:yjit_enabled) { false }

          before { allow(RubyVM::ZJIT).to receive(:enabled?).and_return(true) }

          it 'has started it' do
            described_class.start_jit('zjit with 50 profiles')

            expect(RubyVM::ZJIT).to have_received(:enable)
          end
        end
      end
    end
  end
end

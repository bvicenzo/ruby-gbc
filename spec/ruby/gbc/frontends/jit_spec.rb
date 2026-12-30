# frozen_string_literal: true

require 'ruby/gbc/frontends/jit'

RSpec.describe Ruby::Gbc::Frontends::Jit do
  describe '.new' do
    context 'when this Ruby was built without the JIT' do
      before { hide_const('RubyVM::ZJIT') }

      it 'raises Unavailable' do
        expect { described_class.new('zjit') }
          .to raise_error(described_class::Unavailable, 'this Ruby was built without zjit')
      end
    end

    # RUBYOPT=--yjit. Ruby cannot change it, nor turn it off.
    context 'when another JIT is on already' do
      before { allow(RubyVM::YJIT).to receive(:enabled?).and_return(true) }

      it 'raises Unavailable, even for none', :aggregate_failures do
        expect { described_class.new('zjit') }
          .to raise_error(described_class::Unavailable, 'this Ruby runs with yjit already, and not with zjit')
        expect { described_class.new('none') }.to raise_error(described_class::Unavailable)
      end
    end
  end

  describe '.default' do
    context 'when a JIT is on already' do
      before do
        allow(RubyVM::YJIT).to receive_messages(enable: true, enabled?: true)
        allow(RubyVM::ZJIT).to receive_messages(enable: true, enabled?: false)
      end

      it 'is that one, which whoever started Ruby chose', :aggregate_failures do
        described_class.default.start

        expect(RubyVM::YJIT).to have_received(:enable)
        expect(RubyVM::ZJIT).not_to have_received(:enable)
      end
    end

    context 'when none is on' do
      context 'but this Ruby was built without ZJIT' do
        context 'and without YJIT' do
          before do
            hide_const('RubyVM::ZJIT')
            hide_const('RubyVM::YJIT')
          end

          it('is none') { expect { described_class.default.start }.not_to raise_error }
        end

        context 'but with YJIT' do
          before do
            hide_const('RubyVM::ZJIT')
            allow(RubyVM::YJIT).to receive_messages(enable: true, enabled?: false)
          end

          it 'is YJIT' do
            described_class.default.start

            expect(RubyVM::YJIT).to have_received(:enable)
          end
        end
      end

      context 'and this Ruby has ZJIT' do
        before do
          allow(RubyVM::YJIT).to receive_messages(enable: true, enabled?: false)
          allow(RubyVM::ZJIT).to receive_messages(enable: true, enabled?: false)
        end

        it 'is ZJIT', :aggregate_failures do
          described_class.default.start

          expect(RubyVM::ZJIT).to have_received(:enable)
          expect(RubyVM::YJIT).not_to have_received(:enable)
        end
      end
    end
  end

  describe '.running' do
    before { allow(RubyVM::YJIT).to receive(:enabled?).and_return(false) }

    context 'when no JIT is on' do
      before { allow(RubyVM::ZJIT).to receive(:enabled?).and_return(false) }

      it { expect(described_class.running).to be_nil }
    end

    context 'when one is on' do
      before { allow(RubyVM::ZJIT).to receive(:enabled?).and_return(true) }

      it { expect(described_class.running).to eq('zjit') }
    end
  end

  describe '#interpreted_frames' do
    before do
      allow(RubyVM::YJIT).to receive(:enabled?).and_return(false)
      allow(RubyVM::ZJIT).to receive(:enabled?).and_return(false)
    end

    # docs/benchmarks.md, "The JIT starts late"
    context 'when the JIT is YJIT' do
      it('is a second of the game') { expect(described_class.new('yjit').interpreted_frames).to eq(60) }
    end

    # docs/benchmarks.md, "ZJIT without holes in the sound"
    context 'when the JIT is ZJIT' do
      it('is none') { expect(described_class.new('zjit').interpreted_frames).to eq(0) }
    end

    context 'when there is no JIT' do
      it('is none, because nothing starts') { expect(described_class.new('none').interpreted_frames).to eq(0) }
    end
  end

  describe '#start' do
    before { allow(RubyVM::ZJIT).to receive_messages(enable: true, enabled?: false) }

    context 'when the JIT is on already' do
      before { allow(RubyVM::YJIT).to receive_messages(enable: false, enabled?: true) }

      it('leaves it as it is') { expect { described_class.new('yjit').start }.not_to raise_error }
    end

    context 'when none is on' do
      before { allow(RubyVM::YJIT).to receive_messages(enable: true, enabled?: false) }

      it 'turns the one that was asked for on', :aggregate_failures do
        described_class.new('zjit').start

        expect(RubyVM::ZJIT).to have_received(:enable)
        expect(RubyVM::YJIT).not_to have_received(:enable)
      end

      it 'turns none on for `none`', :aggregate_failures do
        described_class.new('none').start

        expect(RubyVM::ZJIT).not_to have_received(:enable)
        expect(RubyVM::YJIT).not_to have_received(:enable)
      end
    end
  end

  describe '#allow_compiling' do
    before do
      allow(RubyVM::YJIT).to receive_messages(enabled?: false, 'max_compile_time_ns=': nil)
      allow(RubyVM::ZJIT).to receive_messages(total_compile_time_ns: 50_000_000, 'max_compile_time_ns=': nil)
    end

    context 'when there is no JIT' do
      before { allow(RubyVM::ZJIT).to receive(:enabled?).and_return(false) }

      it 'changes nothing', :aggregate_failures do
        described_class.new('none').allow_compiling

        expect(RubyVM::ZJIT).not_to have_received(:max_compile_time_ns=)
        expect(RubyVM::YJIT).not_to have_received(:max_compile_time_ns=)
      end
    end

    context 'when there is one' do
      context 'but it has not started yet' do
        before { allow(RubyVM::ZJIT).to receive(:enabled?).and_return(false) }

        it 'changes nothing' do
          described_class.new('zjit').allow_compiling

          expect(RubyVM::ZJIT).not_to have_received(:max_compile_time_ns=)
        end
      end

      context 'and it is on' do
        before { allow(RubyVM::ZJIT).to receive(:enabled?).and_return(true) }

        it 'lets it compile for 4 thousandths of a second more than it has so far', :aggregate_failures do
          described_class.new('zjit').allow_compiling

          expect(RubyVM::ZJIT).to have_received(:max_compile_time_ns=).with(54_000_000)
          expect(RubyVM::YJIT).not_to have_received(:max_compile_time_ns=)
        end
      end
    end
  end
end

# frozen_string_literal: true

require 'tmpdir'
require_relative '../../../bench/cpu_benchmark'

RSpec.describe CpuBenchmark::SourceRewrite do
  describe '.load' do
    let(:directory) { Dir.mktmpdir }
    let(:greeter) { stub_const('RewrittenGreeter', Class.new) }

    before do
      greeter
      File.write(File.join(directory, 'greeter.rb'), "class RewrittenGreeter\n  def greet = 'hello'.dup()\nend\n")
    end

    after { FileUtils.rm_r(directory) }

    context 'when the file does not have what is to be replaced' do
      it 'raises BrokenVariant, because the emulator changed and the variant did not' do
        expect { described_class.load('greeter.rb', { 'goodbye' => 'hi' }, directory:) }
          .to raise_error(CpuBenchmark::BrokenVariant, 'greeter.rb does not have "goodbye" any more')
      end
    end

    context 'when the file has it, and it is given as a text' do
      it 'loads the file with the replacement' do
        described_class.load('greeter.rb', { '.dup(' => '.upcase(' }, directory:)

        expect(greeter.new.greet).to eq('HELLO')
      end
    end

    context 'when the file has it, and it is given as a pattern' do
      it 'loads the file with the replacement' do
        described_class.load('greeter.rb', { /h(ell)o/ => 'y\1ow' }, directory:)

        expect(greeter.new.greet).to eq('yellow')
      end
    end
  end
end

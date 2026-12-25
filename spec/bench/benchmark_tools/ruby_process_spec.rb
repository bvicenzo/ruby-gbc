# frozen_string_literal: true

require 'tempfile'
require_relative '../../../bench/benchmark_tools'

RSpec.describe BenchmarkTools::RubyProcess do
  describe '#last_line' do
    subject(:process) { described_class.new(script.path) }

    let(:script) { Tempfile.create(['measure', '.rb']).tap { |file| file.write(program) && file.flush } }

    after { File.delete(script.path) }

    context 'when the script fails' do
      let(:program) { 'exit 1' }

      it 'raises FailedRun, with what was asked for' do
        expect { process.last_line('interpreter', 'baseline', '3') }
          .to raise_error(BenchmarkTools::FailedRun, /\Athe benchmark failed: measure.*\.rb interpreter baseline 3\z/)
      end
    end

    context 'when the script does its work' do
      let(:program) do
        <<~RUBY
          puts 'something else that the program says'
          puts [*ARGV, RubyVM::YJIT.enabled?, defined?(Bundler).inspect].join(' ')
        RUBY
      end

      around do |example|
        options = ENV.fetch('RUBYOPT', nil)
        ENV['RUBYOPT'] = [options, '--yjit'].compact.join(' ')
        example.run
      ensure
        ENV['RUBYOPT'] = options
      end

      it 'gives its last line, and the script got the arguments, and neither our JIT nor Bundler' do
        expect(process.last_line('interpreter', 'baseline', '3')).to eq("interpreter baseline 3 false nil\n")
      end
    end
  end
end

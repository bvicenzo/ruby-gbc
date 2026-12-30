# frozen_string_literal: true

require 'fileutils'
require 'tmpdir'

require_relative '../../../bench/spinel_benchmark'
require_relative '../../support/tiny_spinel'

RSpec.describe SpinelBenchmark::Workaround do
  describe '.all' do
    let(:root) { Dir.mktmpdir }

    before { FileUtils.cp_r(File.join(BenchmarkTools::REPOSITORY, 'lib'), root) }

    after { FileUtils.remove_entry(root) }

    it 'gives those of the repository, which fit the code as it is now', :aggregate_failures do
      expect(described_class.all.map(&:name)).to contain_exactly('members_in_the_class_body', 'sum_with_a_start')
      expect { described_class.all.each { |workaround| workaround.apply(root) } }.not_to raise_error
    end
  end

  describe '#needed?' do
    subject(:workaround) { described_class.new('greeting', directory:) }

    let(:directory) { Dir.mktmpdir }
    let(:spinel) { File.join(directory, 'bin/spinel') }

    before { File.write(File.join(directory, 'greeting.rb'), "puts 'hello'") }

    after { FileUtils.remove_entry(directory) }

    context 'when Spinel refuses the small program' do
      before { TinySpinel.install(spinel, TinySpinel::STRICT_COMPILER) }

      it 'is needed' do
        expect(workaround).to be_needed(spinel)
      end
    end

    context 'when Spinel compiles the small program' do
      context 'but it does something else than in Ruby' do
        before { TinySpinel.install(spinel, TinySpinel.compiler_of_programs_that_print('goodbye')) }

        it 'is needed' do
          expect(workaround).to be_needed(spinel)
        end
      end

      context 'and it does the same as in Ruby' do
        before { TinySpinel.install(spinel, TinySpinel.compiler_of_programs_that_print('hello')) }

        it 'is not needed' do
          expect(workaround).not_to be_needed(spinel)
        end
      end
    end
  end

  describe '#apply' do
    subject(:workaround) { described_class.new('greeting', directory:) }

    let(:directory) { Dir.mktmpdir }
    let(:code) { File.join(directory, 'code.rb') }

    before { File.write(File.join(directory, 'greeting.patch'), <<~PATCH) }
      --- a/code.rb
      +++ b/code.rb
      @@ -1 +1 @@
      -puts 'hello'
      +puts 'good morning'
    PATCH

    after { FileUtils.remove_entry(directory) }

    context 'when the code is no longer the one of the patch' do
      before { File.write(code, "puts 'good night'\n") }

      it 'raises an error with the name of the workaround' do
        expect { workaround.apply(directory) }
          .to raise_error(BenchmarkTools::Error, /\Athe workaround greeting does not fit the code any more:\n.*FAILED/m)
      end
    end

    context 'when the code is the one of the patch' do
      before { File.write(code, "puts 'hello'\n") }

      it 'changes it' do
        workaround.apply(directory)

        expect(File.read(code)).to eq("puts 'good morning'\n")
      end
    end
  end
end

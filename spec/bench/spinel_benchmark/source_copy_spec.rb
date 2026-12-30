# frozen_string_literal: true

require 'fileutils'
require 'tmpdir'

require_relative '../../../bench/spinel_benchmark'

RSpec.describe SpinelBenchmark::SourceCopy do
  describe '#path_of' do
    subject(:copy) { described_class.new(directory:, repository:, workarounds: [workaround]) }

    let(:repository) { Dir.mktmpdir }
    let(:directory) { File.join(repository, 'tmp/source') }
    let(:program) { File.join(repository, 'spinel/frames.rb') }

    before do
      %w[lib bench spinel spec/support spec/fixtures roms]
        .each { |folder| FileUtils.mkdir_p(File.join(repository, folder)) }
      File.write(program, 'puts 1')
      File.write(File.join(repository, 'roms/game.gb'), 'a game')
    end

    after { FileUtils.remove_entry(repository) }

    context 'when Spinel does not need a workaround any more' do
      let(:workaround) { instance_double(SpinelBenchmark::Workaround, name: 'greeting', needed?: false, apply: nil) }

      it 'leaves it out, and says that it can be deleted', :aggregate_failures do
        expect { copy.path_of(program, compiler: 'spinel') }
          .to output("Spinel does not need the workaround greeting any more: it can be deleted\n").to_stderr
        expect(workaround).not_to have_received(:apply)
      end
    end

    context 'when Spinel still needs a workaround' do
      let(:workaround) { instance_double(SpinelBenchmark::Workaround, needed?: true) }

      before do
        allow(workaround).to receive(:apply) { |root| File.write(File.join(root, 'spinel/frames.rb'), 'puts 2') }
      end

      context 'and there is no copy yet' do
        it 'gives the program of a copy that has it, and leaves the repository as it is', :aggregate_failures do
          path = copy.path_of(program, compiler: 'spinel')

          expect(path).to eq(File.join(directory, 'spinel/frames.rb'))
          expect(File.read(path)).to eq('puts 2')
          expect(File.read(program)).to eq('puts 1')
        end

        it 'has the games where the programs look for them' do
          copy.path_of(program, compiler: 'spinel')

          expect(File.read(File.join(directory, 'roms/game.gb'))).to eq('a game')
        end
      end

      context 'and there is a copy of before' do
        before do
          copy.path_of(program, compiler: 'spinel')
          File.write(File.join(repository, 'lib/new.rb'), 'puts 3')
        end

        it 'copies the code again, but asks only once whether the workaround is needed', :aggregate_failures do
          copy.path_of(program, compiler: 'spinel')

          expect(File).to exist(File.join(directory, 'lib/new.rb'))
          expect(File.read(File.join(repository, 'roms/game.gb'))).to eq('a game')
          expect(workaround).to have_received(:needed?).with('spinel').once
        end
      end
    end
  end
end

# frozen_string_literal: true

require 'digest'
require 'fileutils'
require 'rake'
require 'tmpdir'

RSpec.describe 'rake rom:header', type: :task do
  describe '#invoke' do
    subject(:task) { Rake::Task['rom:header'] }

    around do |example|
      Rake.with_application do
        load File.expand_path('../../rakelib/rom_header.rake', __dir__)
        example.run
      end
    rescue SystemExit
      # RSpec lets this one through, and the run would end here without a failure to show.
      raise 'The task stopped, and the example did not expect it'
    end

    context 'when no ROM is given' do
      before { stub_const('ENV', {}) }

      it 'fails, showing how to give one' do
        expect { task.invoke }.to fail_the_task.and output(/rom:header ROM=/).to_stderr
      end
    end

    context 'when the ROM given is empty, as an unset variable of the shell' do
      before { stub_const('ENV', { 'ROM' => '' }) }

      it 'fails, showing how to give one' do
        expect { task.invoke }.to fail_the_task.and output(/rom:header ROM=/).to_stderr
      end
    end

    context 'when a ROM is given' do
      let(:directory) { Dir.mktmpdir }
      let(:path) { File.join(directory, 'Game [v1.1] (USA, Europe).gb') }

      before { stub_const('ENV', { 'ROM' => path }) }

      after { FileUtils.remove_entry(directory) }

      context 'but there is no such file' do
        it 'fails with a sentence that names it' do
          expect { task.invoke }
            .to fail_the_task.and output(/\A#{Regexp.escape(path)}: No such file or directory\n\z/).to_stderr
        end
      end

      context 'but the file is not a Game Boy ROM' do
        before { File.binwrite(path, "Just a text.\n" * 100) }

        it 'fails with a sentence that says so' do
          expect { task.invoke }
            .to fail_the_task.and output(/\A#{Regexp.escape(path)}: not a Game Boy ROM: .*\n\z/).to_stderr
        end
      end

      context 'but the file is cut short' do
        before { File.binwrite(path, RomImage.build(rom_size: 0x01, length: 32_768)) }

        it 'fails with a sentence that says so' do
          expect { task.invoke }
            .to fail_the_task.and output(/\A#{Regexp.escape(path)}: incomplete ROM: .*\n\z/).to_stderr
        end
      end

      context 'and the file is a ROM' do
        let(:image) { RomImage.build(title: 'TETRIS') }

        before { File.binwrite(path, image) }

        it 'prints the header and the SHA-256 of the file' do
          expect { task.invoke }
            .to output(/\ATitle: +TETRIS\n.*^SHA-256: +#{Digest::SHA256.hexdigest(image)}\n\z/m).to_stdout
        end
      end
    end

    # Rake moves to the folder of the Rakefile before it runs a task.
    context 'when the path is relative to a folder other than that of the Rakefile' do
      let(:directory) { Dir.mktmpdir }

      before do
        File.binwrite(File.join(directory, 'game.gb'), RomImage.build(title: 'TETRIS'))
        stub_const('ENV', { 'ROM' => 'game.gb' })
        allow(Rake).to receive(:original_dir).and_return(directory)
      end

      after { FileUtils.remove_entry(directory) }

      it 'finds the file from the folder where rake was called' do
        expect { task.invoke }.to output(/\ATitle: +TETRIS\n/).to_stdout
      end
    end
  end
end

# frozen_string_literal: true

require 'ruby/gbc/saves'
require 'tmpdir'

RSpec.describe Ruby::Gbc::Saves::AtomicFile do
  describe '#ensure_writable' do
    subject(:file) { described_class.new('saves/game.sav') }

    around { |example| Dir.mktmpdir { |folder| Dir.chdir(folder) { example.run } } }

    context 'when nobody may write in the folder' do
      before { Dir.mkdir('saves', 0o500) }

      it 'raises what the system would say, with the name of the file' do
        expect { file.ensure_writable }.to raise_error(Errno::EACCES, %r{saves/game\.sav\z})
      end
    end

    context 'when the folder does not exist' do
      it 'creates it, and no file' do
        file.ensure_writable

        expect(Dir.children('saves')).to be_empty
      end
    end
  end

  describe '#write' do
    subject(:file) { described_class.new('saves/game.sav') }

    around { |example| Dir.mktmpdir { |folder| Dir.chdir(folder) { example.run } } }

    context 'when the folder does not exist' do
      it 'creates it, and writes the bytes, for whom the system lets read any new file', :aggregate_failures do
        file.write("\x00\xFF".b)

        expect(File.binread('saves/game.sav')).to eq("\x00\xFF".b)
        expect(File.stat('saves/game.sav').mode & 0o777).to eq(0o666 & ~File.umask)
      end
    end

    context 'when it cannot be written' do
      before { Dir.mkdir('saves', 0o500) }

      it 'raises what the system says, with the name of the file, and not that of the other' do
        expect { file.write('new') }.to raise_error(Errno::EACCES, %r{saves/game\.sav\z})
      end
    end

    # A file cannot have a name of more than 255 bytes in most systems.
    context 'when the name of the file is as long as a name can be' do
      let(:longest_name) { "#{'a' * 251}.sav" }

      it 'writes it' do
        described_class.new(longest_name).write('new')

        expect(Dir.children('.')).to eq([longest_name])
      end
    end

    context 'when it is interrupted before the end' do
      before do
        file.write('old')
        allow(File).to receive(:rename).and_raise(Interrupt)
      end

      it 'leaves the old file whole, and nothing else', :aggregate_failures do
        expect { file.write('new') }.to raise_error(Interrupt)
        expect(File.read('saves/game.sav')).to eq('old')
        expect(Dir.children('saves')).to eq(['game.sav'])
      end
    end

    context 'when there is a file already' do
      before { file.write('old') }

      it 'takes its place, and leaves nothing else', :aggregate_failures do
        File.chmod(0o640, 'saves/game.sav')
        file.write('new')

        expect(File.read('saves/game.sav')).to eq('new')
        expect(File.stat('saves/game.sav').mode & 0o777).to eq(0o640)
        expect(Dir.children('saves')).to eq(['game.sav'])
      end
    end

    context 'when the file is a link to another file' do
      before do
        Dir.mkdir('saves')
        File.write('elsewhere.sav', 'old')
        File.symlink('../elsewhere.sav', 'saves/game.sav')
      end

      it 'writes that one, and keeps the link', :aggregate_failures do
        file.write('new')

        expect(File.read('elsewhere.sav')).to eq('new')
        expect(File).to be_symlink('saves/game.sav')
      end
    end
  end
end

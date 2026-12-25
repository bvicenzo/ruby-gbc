# frozen_string_literal: true

require 'ruby/gbc/saves'
require 'tmpdir'

RSpec.describe Ruby::Gbc::Saves::BatteryFile do
  describe '#read' do
    subject(:file) { described_class.new('game.sav') }

    around { |example| Dir.mktmpdir { |folder| Dir.chdir(folder) { example.run } } }

    context 'when there is no file' do
      it('gives nothing') { expect(file.read(size: 4)).to be_nil }
    end

    # What is there may be the only copy of a game, on a disk that is not connected now.
    context 'when the save is a link to a file that is not there' do
      before { File.symlink('elsewhere/game.sav', 'game.sav') }

      it 'raises InvalidSave, with where the link goes' do
        expect { file.read(size: 4) }.to raise_error(
          Ruby::Gbc::Saves::InvalidSave,
          'game.sav is a link to elsewhere/game.sav, which is not there'
        )
      end
    end

    context 'when the file has one byte less than the RAM' do
      before { File.binwrite('game.sav', 'abc') }

      it 'raises InvalidSave, with both sizes' do
        expect { file.read(size: 4) }.to raise_error(
          Ruby::Gbc::Saves::InvalidSave,
          'game.sav is not a save of this game: it has 3 bytes, and the RAM of the cartridge 4'
        )
      end
    end

    context 'when the file has one byte more than the RAM' do
      before { File.binwrite('game.sav', 'abcde') }

      it { expect { file.read(size: 4) }.to raise_error(Ruby::Gbc::Saves::InvalidSave, /5 bytes/) }
    end

    context 'when the file has more than the RAM, and the clock may have as much' do
      before { File.binwrite('game.sav', 'abcdef') }

      it 'gives it all' do
        expect(file.read(size: 4, clock_sizes: [0, 2])).to eq([97, 98, 99, 100, 101, 102])
      end
    end

    context 'when the file has the size of the RAM' do
      before { File.binwrite('game.sav', "\x00\x7F\x80\xFF".b) }

      it('gives its bytes') { expect(file.read(size: 4)).to eq([0x00, 0x7F, 0x80, 0xFF]) }
    end
  end

  describe '#ensure_writable' do
    subject(:file) { described_class.new('saves/game.sav') }

    around { |example| Dir.mktmpdir { |folder| Dir.chdir(folder) { example.run } } }

    context 'when nobody may write in the folder' do
      before { Dir.mkdir('saves', 0o500) }

      it 'raises what the system would say, with the name of the save' do
        expect { file.ensure_writable }.to raise_error(Errno::EACCES, %r{saves/game\.sav\z})
      end
    end

    context 'when the folder does not exist' do
      it 'creates it, and no save' do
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
        file.write([0x00, 0xFF])

        expect(File.binread('saves/game.sav')).to eq("\x00\xFF".b)
        expect(File.stat('saves/game.sav').mode & 0o777).to eq(0o666 & ~File.umask)
      end
    end

    context 'when it cannot be written' do
      before { Dir.mkdir('saves', 0o500) }

      it 'raises what the system says, with the name of the save, and not that of the other file' do
        expect { file.write([1]) }.to raise_error(Errno::EACCES, %r{saves/game\.sav\z})
      end
    end

    # A file cannot have a name of more than 255 bytes in most systems.
    context 'when the name of the save is as long as a name can be' do
      let(:longest_name) { "#{'a' * 251}.sav" }

      it 'writes it' do
        described_class.new(longest_name).write([1])

        expect(Dir.children('.')).to eq([longest_name])
      end
    end

    context 'when it is interrupted before the end' do
      before do
        file.write([1, 1])
        allow(File).to receive(:rename).and_raise(Interrupt)
      end

      it 'leaves the old save whole, and nothing else', :aggregate_failures do
        expect { file.write([2, 2]) }.to raise_error(Interrupt)
        expect(File.binread('saves/game.sav').bytes).to eq([1, 1])
        expect(Dir.children('saves')).to eq(['game.sav'])
      end
    end

    context 'when there is a save already' do
      before { file.write([1, 1]) }

      it 'takes its place, and leaves nothing else', :aggregate_failures do
        File.chmod(0o640, 'saves/game.sav')
        file.write([2, 2])

        expect(File.binread('saves/game.sav').bytes).to eq([2, 2])
        expect(File.stat('saves/game.sav').mode & 0o777).to eq(0o640)
        expect(Dir.children('saves')).to eq(['game.sav'])
      end
    end

    context 'when the save is a link to another file' do
      before do
        Dir.mkdir('saves')
        File.write('elsewhere.sav', 'old')
        File.symlink('../elsewhere.sav', 'saves/game.sav')
      end

      it 'writes that one, and keeps the link', :aggregate_failures do
        file.write([2, 2])

        expect(File.binread('elsewhere.sav').bytes).to eq([2, 2])
        expect(File).to be_symlink('saves/game.sav')
      end
    end
  end
end

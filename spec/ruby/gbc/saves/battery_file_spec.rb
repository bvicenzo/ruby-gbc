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
          'game.sav is not a save of this game: it has 3 bytes, and should have 4'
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

    before { Dir.mkdir('saves', 0o500) }

    it('raises what the system would say') { expect { file.ensure_writable }.to raise_error(Errno::EACCES) }
  end

  # How it is written is in the specs of AtomicFile.
  describe '#write' do
    subject(:file) { described_class.new('saves/game.sav') }

    around { |example| Dir.mktmpdir { |folder| Dir.chdir(folder) { example.run } } }

    it 'writes the bytes' do
      file.write([0x00, 0xFF])

      expect(File.binread('saves/game.sav')).to eq("\x00\xFF".b)
    end
  end
end

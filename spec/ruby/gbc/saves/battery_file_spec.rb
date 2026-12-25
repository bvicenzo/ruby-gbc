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

    context 'when the file has the size of the RAM' do
      before { File.binwrite('game.sav', "\x00\x7F\x80\xFF".b) }

      it('gives its bytes') { expect(file.read(size: 4)).to eq([0x00, 0x7F, 0x80, 0xFF]) }
    end
  end

  describe '#write' do
    subject(:file) { described_class.new('saves/game.sav') }

    around { |example| Dir.mktmpdir { |folder| Dir.chdir(folder) { example.run } } }

    context 'when the folder does not exist' do
      it 'creates it, and writes the bytes' do
        file.write([0x00, 0xFF])

        expect(File.binread('saves/game.sav')).to eq("\x00\xFF".b)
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
        file.write([2, 2])

        expect(File.binread('saves/game.sav').bytes).to eq([2, 2])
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

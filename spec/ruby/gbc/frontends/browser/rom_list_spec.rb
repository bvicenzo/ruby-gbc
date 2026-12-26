# frozen_string_literal: true

require 'fileutils'
require 'ruby/gbc'
require 'ruby/gbc/frontends/browser'
require 'tmpdir'

RSpec.describe Ruby::Gbc::Frontends::Browser::RomList do
  describe '#roms' do
    subject(:rom_list) { described_class.new('games', directory:) }

    let(:directory) { Ruby::Gbc::Saves::Directory.new({ 'XDG_DATA_HOME' => Dir.pwd }) }

    around { |example| Dir.mktmpdir { |folder| Dir.chdir(folder) { example.run } } }

    context 'when the folder is not there' do
      it { expect { rom_list.roms }.to raise_error(Errno::ENOENT) }
    end

    context 'when the folder has nothing that is a game' do
      before do
        FileUtils.mkdir_p('games/folder.gb')
        %w[notes.txt .hidden.gb game.sav].each { |name| File.write("games/#{name}", '') }
      end

      it { expect(rom_list.roms).to eq([]) }
    end

    context 'when the folder has games' do
      before do
        Dir.mkdir('games')
        File.binwrite('games/b.GB', RomImage.build(title: 'zelda'))
        File.binwrite('games/a.gbc', RomImage.build(title: 'Tetris', cgb_flag: 0xC0))
      end

      it 'has them by the titles of the cartridges, in capitals', :aggregate_failures do
        expect(rom_list.roms.map(&:title)).to eq(%w[TETRIS ZELDA])
        expect(rom_list.roms.first.to_h)
          .to include(path: 'games/a.gbc', file_name: 'A', cgb_support: :required, has_save: false, has_states: false)
      end
    end

    context 'when a cartridge has no title' do
      before do
        Dir.mkdir('games')
        File.binwrite('games/my game.gb', RomImage.build)
      end

      it 'has the name of the file' do
        expect(rom_list.roms.first).to have_attributes(title: 'MY GAME', cgb_support: :none)
      end
    end

    context 'when the names of the files have bytes that are not text' do
      before do
        Dir.mkdir('games')
        File.write("games/notes.t\xE9", '')
        File.binwrite("games/caf\xE9.gb", RomImage.build)
      end

      it('has the games') { expect(rom_list.roms.map(&:title)).to eq(['CAF?']) }
    end

    context 'when a game is a link to a file that is not there any more' do
      before do
        Dir.mkdir('games')
        File.symlink('gone.gb', 'games/lost.gb')
      end

      it('is there, for the preview to say why') { expect(rom_list.roms.map(&:title)).to eq(['LOST']) }
    end

    context 'when a file is not a ROM' do
      before do
        Dir.mkdir('games')
        File.write('games/broken.gb', '')
      end

      it 'is there with its name, and nobody knows for which console it is' do
        expect(rom_list.roms.first).to have_attributes(title: 'BROKEN', cgb_support: nil)
      end
    end

    context 'when a game has a save and a state' do
      before do
        FileUtils.mkdir_p(%w[games ruby-gbc/saves ruby-gbc/states/game])
        File.binwrite('games/game.gb', RomImage.build)
        File.write('ruby-gbc/saves/game.sav', '')
        File.write('ruby-gbc/states/game/4.state', '')
      end

      it { expect(rom_list.roms.first).to have_attributes(has_save: true, has_states: true) }
    end
  end
end

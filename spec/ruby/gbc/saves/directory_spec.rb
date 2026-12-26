# frozen_string_literal: true

require 'ruby/gbc/saves'

RSpec.describe Ruby::Gbc::Saves::Directory do
  describe '#path_for' do
    subject(:directory) { described_class.new({ 'XDG_DATA_HOME' => '/data' }) }

    it 'is in the folder of the saves, with the name of the ROM and another ending' do
      expect(directory.path_for('/any/folder/The Game.gbc')).to eq('/data/ruby-gbc/saves/The Game.sav')
    end
  end

  describe '#state_path_for' do
    subject(:directory) { described_class.new({ 'XDG_DATA_HOME' => '/data' }) }

    it 'is in a folder of the game, with the number of the slot' do
      expect(directory.state_path_for('/any/folder/The Game.gbc', 3)).to eq('/data/ruby-gbc/states/The Game/3.state')
    end
  end

  describe '#preview_path_for' do
    subject(:directory) { described_class.new({ 'XDG_DATA_HOME' => '/data' }) }

    it 'is in the folder of the previews, with what identifies the ROM' do
      expect(directory.preview_path_for('0a1b')).to eq('/data/ruby-gbc/previews/0a1b.state')
    end
  end
end

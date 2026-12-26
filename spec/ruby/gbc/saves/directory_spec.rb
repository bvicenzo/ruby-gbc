# frozen_string_literal: true

require 'ruby/gbc/saves'

RSpec.describe Ruby::Gbc::Saves::Directory do
  describe '#path_for' do
    subject(:directory) { described_class.new({ 'XDG_DATA_HOME' => '/data' }) }

    it 'is in the folder of the saves, with the name of the ROM and another ending' do
      expect(directory.path_for('/any/folder/The Game.gbc')).to eq('/data/ruby-gbc/saves/The Game.sav')
    end
  end
end

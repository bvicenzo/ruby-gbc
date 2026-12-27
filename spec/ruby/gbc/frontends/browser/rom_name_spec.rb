# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/browser'

RSpec.describe Ruby::Gbc::Frontends::Browser::RomName do
  describe '.of' do
    context 'when the file has no tags' do
      it 'is its name, in letters that can be written, and without the extension' do
        expect(described_class.of('games/Pokémon Red.gb')).to have_attributes(name: 'POKEMON RED', tags: '')
      end
    end

    context 'when the file has tags' do
      it 'has them apart' do
        expect(described_class.of('Tetris (World) (Rev 1) [!].gb'))
          .to have_attributes(name: 'TETRIS', tags: '(WORLD) (REV 1) [!]')
      end
    end

    context 'when a tag is in the middle of the name' do
      it 'leaves one space there' do
        expect(described_class.of('Tetris (World) Plus.gb')).to have_attributes(name: 'TETRIS PLUS', tags: '(WORLD)')
      end
    end

    context 'when the name is only a tag' do
      it('has that as its name') { expect(described_class.of(' (1).gb')).to have_attributes(name: '(1)', tags: '') }
    end
  end
end

# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/browser'

RSpec.describe Ruby::Gbc::Frontends::Browser::Screen do
  describe '#list' do
    subject(:screen) { described_class.new }

    let(:roms) { Array.new(8) { |number| Ruby::Gbc::Frontends::Browser::Rom.new(**game, title: "GAME #{number}") } }

    context 'when the game in focus has a preview, a save, a state and uses the Color' do
      let(:cursor) { Ruby::Gbc::Frontends::Screens::Cursor.new(size: 8, rows: 6, focus: 1) }
      let(:game) { { path: '', file_name: 'MY FILE', cgb_support: :optional, has_save: true, has_states: true } }

      it 'has them on the right of the picture, and the titles below' do
        picture = screen.list(roms:, cursor:, preview: [0x001F] * 23_040, problem: nil)

        expect(WrittenText.rows_of(picture)).to include(
          1 => '            BOTH',
          3 => '            ♥ SAVE',
          4 => '            ★ STATE',
          10 => 'MY FILE',
          12 => ' GAME 0           C',
          13 => '▶GAME 1           C',
          17 => ' GAME 5           C▼'
        )
      end

      it 'has the preview at half its size', :aggregate_failures do
        rows = screen.list(roms:, cursor:, preview: [0x001F] * 23_040, problem: nil).each_slice(160).to_a

        expect(rows[4][8, 80]).to eq([0x001F] * 80)
        expect(rows[75][8, 80]).to eq([0x001F] * 80)
      end
    end

    context 'when the game in focus is of the original, and has nothing yet' do
      let(:cursor) { Ruby::Gbc::Frontends::Screens::Cursor.new(size: 8, rows: 6, focus: 1) }
      let(:game) { { path: '', file_name: 'MY FILE', cgb_support: :none, has_save: false, has_states: false } }

      it 'says only for which console it is' do
        picture = screen.list(roms:, cursor:, preview: nil, problem: nil)

        expect(WrittenText.rows_of(picture))
          .to include(1 => '            ORIGINAL', 3 => '', 4 => '', 12 => ' GAME 0', 17 => ' GAME 5            ▼')
      end
    end

    context 'when the game in focus cannot be played' do
      let(:cursor) { Ruby::Gbc::Frontends::Screens::Cursor.new(size: 8, rows: 6, focus: 1) }
      let(:game) { { path: '', file_name: 'MY FILE', cgb_support: nil, has_save: false, has_states: false } }

      it 'says why where the picture would be, in rows of 10 letters, and cuts what is longer' do
        problem = 'not a ROM: it has 0 bytes, extraordinarily few'
        picture = screen.list(roms:, cursor:, preview: nil, problem:)

        expect(WrittenText.rows_of(picture)).to include(
          1 => ' NOT A ROM:',
          2 => ' IT HAS 0',
          3 => ' BYTES,',
          4 => ' EXTRAORDIN',
          5 => ' ARILY FEW',
          6 => ''
        )
      end
    end

    context 'when the cursor is at the end of the list' do
      let(:cursor) { Ruby::Gbc::Frontends::Screens::Cursor.new(size: 8, rows: 6, focus: 7) }
      let(:game) { { path: '', file_name: 'MY FILE', cgb_support: :none, has_save: false, has_states: false } }

      it 'shows that there is more above' do
        picture = screen.list(roms:, cursor:, preview: nil, problem: nil)

        expect(WrittenText.rows_of(picture)).to include(12 => ' GAME 2            ▲', 17 => '▶GAME 7')
      end
    end
  end

  describe '#empty' do
    subject(:screen) { described_class.new }

    context 'when the path of the folder fits' do
      it 'says that it has no games' do
        expect(WrittenText.rows_of(screen.empty('roms')))
          .to include(6 => ' NO GAMES IN', 7 => ' THIS FOLDER:', 9 => 'ROMS')
      end
    end

    context 'when the path of the folder is long' do
      it 'has the last 20 letters of it' do
        expect(WrittenText.rows_of(screen.empty('/home/ana/games/game-boy')))
          .to include(9 => 'E/ANA/GAMES/GAME-BOY')
      end
    end
  end
end

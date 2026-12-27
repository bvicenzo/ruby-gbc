# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/browser'

RSpec.describe Ruby::Gbc::Frontends::Browser::Screen do
  describe '#list' do
    subject(:screen) { described_class.new }

    let(:roms) { Array.new(12) { |number| Ruby::Gbc::Frontends::Browser::Rom.new(**game, name: "GAME #{number}") } }

    context 'when the games have saves and states, and that in focus has a preview' do
      let(:cursor) { Ruby::Gbc::Frontends::Screens::Cursor.new(size: 12, rows: 10, focus: 1) }
      let(:game) { { path: '', tags: '(EUROPE)', cgb_support: :optional, has_save: true, has_states: true } }

      it 'has what the name of the file and the header say below the preview, and then ten games with their marks' do
        picture = screen.list(roms:, cursor:, preview: [0x001F] * 23_040, problem: nil)

        expect(WrittenText.rows_of(picture)).to include(
          20 => '                (EUROPE)',
          21 => '           FOR BOTH CONSOLES',
          22 => '',
          23 => '   GAME 0                           ♥★',
          24 => '  ▶GAME 1                           ♥★',
          32 => '   GAME 9                           ♥★▼',
          33 => ''
        )
      end

      it 'has the preview at its size, in the middle', :aggregate_failures do
        rows = screen.list(roms:, cursor:, preview: [0x001F] * 23_040, problem: nil).each_slice(320).to_a

        expect(rows.values_at(8, 151).map { |row| row[80, 160] }).to eq([[0x001F] * 160] * 2)
        expect(rows[8].values_at(78, 241)).to eq([Ruby::Gbc::Frontends::Screens::Colours::BACKGROUND] * 2)
      end
    end

    context 'when the games have nothing yet, and that in focus is of the original' do
      let(:cursor) { Ruby::Gbc::Frontends::Screens::Cursor.new(size: 12, rows: 10, focus: 1) }
      let(:game) { { path: '', tags: '', cgb_support: :none, has_save: false, has_states: false } }

      it 'has no marks, and says for which console it is' do
        picture = screen.list(roms:, cursor:, preview: nil, problem: nil)

        expect(WrittenText.rows_of(picture))
          .to include(20 => '', 21 => '            FOR THE ORIGINAL', 23 => '   GAME 0', 24 => '  ▶GAME 1')
      end
    end

    context 'when the game in focus is only for the Color' do
      let(:cursor) { Ruby::Gbc::Frontends::Screens::Cursor.new(size: 12, rows: 10, focus: 1) }
      let(:game) { { path: '', tags: '', cgb_support: :required, has_save: false, has_states: false } }

      it 'says so' do
        picture = screen.list(roms:, cursor:, preview: nil, problem: nil)

        expect(WrittenText.rows_of(picture)).to include(21 => '             FOR THE COLOR')
      end
    end

    context 'when the game in focus cannot be played' do
      let(:cursor) { Ruby::Gbc::Frontends::Screens::Cursor.new(size: 12, rows: 10, focus: 1) }
      let(:game) { { path: '', tags: '', cgb_support: nil, has_save: false, has_states: false } }

      it 'says why in the middle of where the picture would be, in rows of 20 letters' do
        picture = screen.list(roms:, cursor:, preview: nil, problem: 'not a ROM: it has 0 bytes, few')

        expect(WrittenText.rows_of(picture))
          .to include(9 => '          NOT A ROM: IT HAS 0', 10 => '               BYTES, FEW', 21 => '')
      end

      it 'leaves out what does not fit there' do
        picture = screen.list(roms:, cursor:, preview: nil, problem: 'extraordinarily ' * 30)

        expect(WrittenText.rows_of(picture))
          .to include(0 => '', 1 => '            EXTRAORDINARILY', 18 => '            EXTRAORDINARILY', 19 => '')
      end
    end

    context 'when the names are longer than their rows' do
      let(:cursor) { Ruby::Gbc::Frontends::Screens::Cursor.new(size: 2, rows: 10) }
      let(:game) { { path: '', tags: '', cgb_support: :none, has_save: true, has_states: false } }

      it 'has their first and last letters, so that two of a series are not the same' do
        names = ['LEGEND OF ZELDA, THE - ORACLE OF AGES', 'LEGEND OF ZELDA, THE - ORACLE OF SEASONS']
        roms = names.map { |name| Ruby::Gbc::Frontends::Browser::Rom.new(**game, name:) }
        picture = screen.list(roms:, cursor:, preview: nil, problem: nil)

        expect(WrittenText.rows_of(picture))
          .to include(23 => '  ▶LEGEND OF ZELDA.. ORACLE OF AGES ♥', 24 => '   LEGEND OF ZELDA..ACLE OF SEASONS ♥')
      end
    end

    context 'when a name just fits in its row' do
      let(:cursor) { Ruby::Gbc::Frontends::Screens::Cursor.new(size: 1, rows: 10) }
      let(:game) { { path: '', tags: '', cgb_support: :none, has_save: true, has_states: false } }

      it 'has all of it' do
        roms = [Ruby::Gbc::Frontends::Browser::Rom.new(**game, name: 'A' * 32)]
        picture = screen.list(roms:, cursor:, preview: nil, problem: nil)

        expect(WrittenText.rows_of(picture)).to include(23 => "  ▶#{'A' * 32} ♥")
      end
    end

    context 'when the cursor is at the end of the list' do
      let(:cursor) { Ruby::Gbc::Frontends::Screens::Cursor.new(size: 12, rows: 10, focus: 11) }
      let(:game) { { path: '', tags: '', cgb_support: :none, has_save: false, has_states: false } }

      it 'shows that there is more above' do
        picture = screen.list(roms:, cursor:, preview: nil, problem: nil)

        expect(WrittenText.rows_of(picture))
          .to include(23 => '   GAME 2                             ▲', 32 => '  ▶GAME 11')
      end
    end
  end

  describe '#empty' do
    subject(:screen) { described_class.new }

    context 'when the path of the folder fits' do
      it 'says that it has no games' do
        expect(WrittenText.rows_of(screen.empty('roms')))
          .to include(15 => '              NO GAMES IN', 17 => '                  ROMS')
      end
    end

    context 'when the path of the folder is long' do
      it 'has the last 38 letters of it' do
        expect(WrittenText.rows_of(screen.empty("/home/#{'a' * 30}/game-boy")))
          .to include(17 => " #{'A' * 29}/GAME-BOY")
      end
    end
  end
end

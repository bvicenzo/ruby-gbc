# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/browser'

RSpec.describe Ruby::Gbc::Frontends::Browser::Menu do
  describe '#choice' do
    subject(:menu) { described_class.new(roms:, preview:, presses:, focus: 1) }

    let(:roms) { Array.new(9) { |number| instance_double(Ruby::Gbc::Frontends::Browser::Rom, path: number.to_s) } }
    let(:preview) { instance_double(Ruby::Gbc::Frontends::Browser::Preview, focus: nil, tick: nil) }
    let(:presses) { Ruby::Gbc::Frontends::Screens::ButtonPresses.new }

    context 'when nothing is pressed' do
      it 'chooses nothing, and the preview goes on with the game that has the cursor', :aggregate_failures do
        expect(menu.choice(0)).to be_nil
        expect(preview).to have_received(:focus).with(roms[1]).once
        expect(preview).to have_received(:tick).once
      end
    end

    context 'when a direction is pressed' do
      it 'goes to the next game or to the next page, and the preview too' do
        places = []
        allow(preview).to receive(:focus) { |rom| places << roms.index(rom) }
        buttons = [Ruby::Gbc::Joypad::DOWN, Ruby::Gbc::Joypad::UP, Ruby::Gbc::Joypad::RIGHT, Ruby::Gbc::Joypad::LEFT]
        buttons.each { |button| menu.choice(button) }

        expect(places).to eq([1, 2, 1, 7, 1])
      end
    end

    context 'when the cursor cannot go any further' do
      it 'leaves the preview as it is' do
        menu.choice(Ruby::Gbc::Joypad::UP)
        menu.choice(0)
        menu.choice(Ruby::Gbc::Joypad::UP)

        expect(preview).to have_received(:focus).twice
      end
    end

    context 'when A is pressed' do
      it('is the game that has the cursor') { expect(menu.choice(Ruby::Gbc::Joypad::A)).to be(roms[1]) }
    end

    context 'when Start is pressed' do
      it('is the game that has the cursor') { expect(menu.choice(Ruby::Gbc::Joypad::START)).to be(roms[1]) }
    end

    context 'when A is held since before the menu' do
      before { presses.pressed(Ruby::Gbc::Joypad::A) }

      it('chooses nothing') { expect(menu.choice(Ruby::Gbc::Joypad::A)).to be_nil }
    end
  end

  describe '#picture' do
    subject(:menu) { described_class.new(roms: [rom], preview:, presses: Ruby::Gbc::Frontends::Screens::ButtonPresses.new) }

    let(:rom) do
      Ruby::Gbc::Frontends::Browser::Rom.new(
        path: '',
        title: 'TETRIS',
        file_name: 'T',
        cgb_support: :none,
        has_save: false,
        has_states: false
      )
    end
    let(:preview) do
      instance_double(Ruby::Gbc::Frontends::Browser::Preview, focus: nil, frame_buffer: nil, problem: 'broken')
    end

    it 'has the games, and what the preview says' do
      expect(WrittenText.rows_of(menu.picture)).to include(1 => ' BROKEN     ORIGINAL', 12 => '▶TETRIS')
    end
  end
end

# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/pause'
require 'ruby/gbc/frontends/settings'
require 'ruby/gbc/frontends/window'

RSpec.describe Ruby::Gbc::Frontends::Pause::Menu do
  describe '#choice' do
    subject(:menu) do
      described_class.new(
        entries: %i[resume save_state load_state quit],
        background: [0] * 92_160,
        presses: Ruby::Gbc::Frontends::Screens::ButtonPresses.new,
        screens: { save_state: -> { slots } },
        unavailable: %i[load_state]
      )
    end

    let(:slots) do
      instance_double(Ruby::Gbc::Frontends::Pause::SlotPicker, choice: nil, picture: [7], listening?: false)
    end
    let(:down) { Ruby::Gbc::Joypad::DOWN }
    let(:accept) { Ruby::Gbc::Joypad::A }

    context 'when an entry without a screen is chosen' do
      it 'is that' do
        buttons = [down, 0, down, 0, down, 0, accept]

        expect(buttons.map { |held| menu.choice(held) }).to eq([nil, nil, nil, nil, nil, nil, :quit])
      end
    end

    context 'when B is pressed' do
      it('goes on') { expect(menu.choice(Ruby::Gbc::Joypad::B)).to eq(:resume) }
    end

    context 'when the entry cannot be chosen' do
      it 'stays there' do
        [down, 0, down, 0, accept].each { |buttons| menu.choice(buttons) }

        expect(WrittenText.rows_of(menu.picture)).to include(19 => '             ▶LOAD STATE')
      end
    end

    context 'when an entry with a screen is chosen' do
      before { [down, 0, accept, 0].each { |buttons| menu.choice(buttons) } }

      it 'opens it, and gives it the presses from then on', :aggregate_failures do
        expect(menu.choice(accept)).to be_nil
        expect(menu.picture).to eq([7])
        expect(slots).to have_received(:choice).with(accept).once
      end

      it 'is what the screen says' do
        allow(slots).to receive(:choice).and_return(:save_state)

        expect(menu.choice(accept)).to eq(:save_state)
      end

      it 'comes back to the same entry, when the screen goes back', :aggregate_failures do
        allow(slots).to receive(:choice).and_return(:back)

        expect(menu.choice(Ruby::Gbc::Joypad::B)).to be_nil
        expect(WrittenText.rows_of(menu.picture)).to include(18 => '             ▶SAVE STATE')
      end
    end
  end

  describe '#show_in' do
    subject(:menu) do
      described_class.new(
        entries: %i[controls],
        background: [0] * 92_160,
        presses: Ruby::Gbc::Frontends::Screens::ButtonPresses.new,
        screens: { controls: -> { controls } }
      )
    end

    let(:controls) do
      instance_double(
        Ruby::Gbc::Frontends::Settings::Controls,
        choice: nil,
        picture: [7],
        listening?: false,
        stop_listening: nil
      )
    end
    let(:window) { instance_double(Ruby::Gbc::Frontends::Window, present_menu: nil, buttons: 0, menu_asked?: false) }

    context 'when nothing happens' do
      it 'shows itself', :aggregate_failures do
        expect(menu.show_in(window)).to be_nil
        expect(window).to have_received(:present_menu).with(menu.picture, listening: false).once
      end
    end

    context 'when who plays asks for the menu again' do
      before { allow(window).to receive(:menu_asked?).and_return(true) }

      it('closes') { expect(menu.show_in(window)).to eq(:resume) }
    end

    context 'when who plays asks for the menu while a screen waits for any key' do
      before do
        allow(window).to receive(:buttons).and_return(Ruby::Gbc::Joypad::A, 0)
        menu.show_in(window)
        allow(controls).to receive(:listening?).and_return(true)
        allow(window).to receive(:menu_asked?).and_return(true)
      end

      it 'stops only that', :aggregate_failures do
        expect(menu.show_in(window)).to be_nil
        expect(window).to have_received(:present_menu).with([7], listening: true).once
        expect(controls).to have_received(:stop_listening).once
      end
    end
  end

  describe '#picture' do
    subject(:menu) do
      described_class.new(
        entries: %i[resume quit],
        background: [0x7FFF] * 92_160,
        presses: Ruby::Gbc::Frontends::Screens::ButtonPresses.new,
        unavailable: %i[quit]
      )
    end

    it 'has the entries in a box, over what was there, darker', :aggregate_failures do
      picture = menu.picture

      expect(WrittenText.rows_of(picture)).to include(
        16 => '                  MENU',
        18 => '             ▶RESUME',
        19 => '              QUIT'
      )
      expect(picture.first).to eq(0x3DEF)
      expect(picture[(15 * 8 * 320) + (12 * 8)]).to eq(Ruby::Gbc::Frontends::Screens::Colours::BACKGROUND)
    end

    it 'has the entries that cannot be chosen in another colour' do
      # The row of QUIT, in lines of pixels.
      colours = menu.picture.each_slice(320).to_a[(19 * 8)...(20 * 8)].flat_map { |line| line[14 * 8, 80] }

      expect(colours.uniq - [Ruby::Gbc::Frontends::Screens::Colours::BACKGROUND])
        .to eq([Ruby::Gbc::Frontends::Screens::Colours::QUIET])
    end
  end
end

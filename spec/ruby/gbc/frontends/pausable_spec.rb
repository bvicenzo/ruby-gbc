# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/command_line'
require 'ruby/gbc/frontends/pausable'
require 'ruby/gbc/frontends/window'

RSpec.describe Ruby::Gbc::Frontends::Pausable do
  describe '#present' do
    subject(:pausable) { described_class.new(window, state_slots:, state_pictures:, preferences:, entries:) }

    let(:state_pictures) { instance_double(Ruby::Gbc::Saves::StatePictures, picture_of: nil) }
    let(:window) do
      instance_double(Ruby::Gbc::Frontends::Window, present: nil, present_menu: nil, say: nil, shut: nil, go_on: nil)
    end
    let(:picture) { [0x7FFF] * 23_040 }
    let(:preferences) { instance_double(Ruby::Gbc::CommandLine::Preferences, save: nil) }

    before { allow(window).to receive_messages(buttons: 0, paused?: false, closed?: false, menu_asked?: false) }

    context 'when nobody asks for the menu' do
      let(:entries) { %i[resume quit] }
      let(:state_slots) { instance_double(Ruby::Gbc::Saves::StateSlots, written: []) }

      it 'is the window, and goes on', :aggregate_failures do
        pausable.present(picture)

        expect(window).to have_received(:present).with(picture).once
        expect(pausable).not_to be_paused
      end
    end

    context 'when somebody asks for the menu' do
      let(:entries) { %i[resume quit] }
      let(:state_slots) { instance_double(Ruby::Gbc::Saves::StateSlots, written: []) }

      before do
        allow(window).to receive(:menu_asked?).and_return(true, false)
        pausable.present(picture)
      end

      it 'pauses, and shows the menu from the next frame on', :aggregate_failures do
        expect(pausable).to be_paused

        pausable.present(picture)
        expect(window).to have_received(:present).once
        expect(window).to have_received(:present_menu).once
      end

      it 'has the picture of the game behind the menu, darker, and as large as a menu', :aggregate_failures do
        pausable.present(picture)

        expect(window).to have_received(:present_menu) do |shown, **|
          expect(shown.size).to eq(92_160)
          expect(shown.values_at(0, -1)).to eq([0x3DEF, 0x3DEF])
        end
      end

      it 'closes the menu when it is asked for again, and ends the pause of the window too', :aggregate_failures do
        allow(window).to receive(:menu_asked?).and_return(true)
        pausable.present(picture)

        expect(window).to have_received(:go_on).once
        expect(pausable).not_to be_paused
        expect(pausable).not_to be_closed
      end

      it 'keeps from the game the button that closed the menu, until it is let go', :aggregate_failures do
        allow(window).to receive(:buttons).and_return(Ruby::Gbc::Joypad::A)
        pausable.present(picture)
        expect(pausable).not_to be_paused
        expect(pausable.buttons).to eq(0)

        allow(window).to receive(:buttons).and_return(0)
        pausable.buttons
        allow(window).to receive(:buttons).and_return(Ruby::Gbc::Joypad::A)
        expect(pausable.buttons).to eq(Ruby::Gbc::Joypad::A)
      end
    end

    context 'when a button is held since before the menu' do
      let(:entries) { %i[resume quit] }
      let(:state_slots) { instance_double(Ruby::Gbc::Saves::StateSlots, written: []) }

      it 'chooses nothing with it' do
        allow(window).to receive_messages(menu_asked?: true, buttons: Ruby::Gbc::Joypad::A)
        pausable.present(picture)
        allow(window).to receive(:menu_asked?).and_return(false)
        pausable.present(picture)

        expect(pausable).to be_paused
      end
    end

    context 'when the menu is open, and its only entry is chosen' do
      let(:state_slots) { instance_double(Ruby::Gbc::Saves::StateSlots, written: []) }

      before do
        allow(window).to receive(:menu_asked?).and_return(true, false)
        pausable.present(picture)
        allow(window).to receive(:buttons).and_return(Ruby::Gbc::Joypad::A)
      end

      context 'and it is to quit' do
        let(:entries) { %i[quit] }

        it 'shuts the window' do
          pausable.present(picture)

          expect(window).to have_received(:shut).once
        end
      end

      context 'and it is to go back to the list' do
        let(:entries) { %i[back_to_list] }

        it 'closes, and says so, and the window stays', :aggregate_failures do
          pausable.present(picture)

          expect(pausable).to be_closed
          expect(pausable.what_next).to eq(:back_to_list)
          expect(window).not_to have_received(:shut)
        end
      end

      context 'and it is to start again' do
        let(:entries) { %i[restart] }

        it 'closes, and says so', :aggregate_failures do
          pausable.present(picture)

          expect(pausable).to be_closed
          expect(pausable.what_next).to eq(:restart)
        end
      end
    end

    context 'when the menu closes, and the settings that were changed cannot be written' do
      let(:entries) { %i[resume] }
      let(:state_slots) { instance_double(Ruby::Gbc::Saves::StateSlots, written: []) }

      before { allow(preferences).to receive(:save).and_return('the settings were not saved: No space') }

      it 'says so, and goes on', :aggregate_failures do
        allow(window).to receive(:menu_asked?).and_return(true)
        2.times { pausable.present(picture) }

        expect(window).to have_received(:say).with('the settings were not saved: No space').once
        expect(pausable).not_to be_closed
      end
    end

    context 'when the menu is open, and a state is chosen' do
      let(:state_slots) do
        instance_double(
          Ruby::Gbc::Saves::StateSlots,
          written: [0],
          all: [0],
          current: 0,
          choose: 'slot 0',
          save: 'saved',
          load: 'loaded'
        )
      end

      before do
        allow(window).to receive(:menu_asked?).and_return(true, false)
        pausable.present(picture)
        allow(window).to receive(:buttons).and_return(Ruby::Gbc::Joypad::A, 0, Ruby::Gbc::Joypad::A)
      end

      context 'and it is to save' do
        let(:entries) { %i[save_state] }

        it 'saves it, says what came of it, and goes on', :aggregate_failures do
          2.times { pausable.present(picture) }
          expect(state_slots).not_to have_received(:save)

          pausable.present(picture)
          expect(window).to have_received(:say).with('saved').once
          expect(pausable).not_to be_paused
        end
      end

      context 'and it is to load' do
        let(:entries) { %i[load_state] }

        it 'loads it, says what came of it, and goes on', :aggregate_failures do
          3.times { pausable.present(picture) }

          expect(window).to have_received(:say).with('loaded').once
          expect(pausable).not_to be_paused
        end
      end
    end
  end

  describe '#buttons' do
    subject(:pausable) do
      described_class.new(window, state_slots: nil, state_pictures: nil, preferences: nil, entries: [])
    end

    let(:window) { instance_double(Ruby::Gbc::Frontends::Window, buttons: Ruby::Gbc::Joypad::A) }

    # The A that chose the game in the list.
    it('leaves out what was held before the game') { expect(pausable.buttons).to eq(0) }
  end

  describe '#paused?' do
    subject(:pausable) do
      described_class.new(window, state_slots: nil, state_pictures: nil, preferences: nil, entries: [])
    end

    let(:window) { instance_double(Ruby::Gbc::Frontends::Window, buttons: 0, paused?: true) }

    it('is, when the window is, with no menu') { expect(pausable).to be_paused }
  end

  describe '#closed?' do
    subject(:pausable) do
      described_class.new(window, state_slots: nil, state_pictures: nil, preferences: nil, entries: [])
    end

    let(:window) { instance_double(Ruby::Gbc::Frontends::Window, buttons: 0, closed?: true) }

    it('is, with the window') { expect(pausable).to be_closed }
  end

  describe '#play' do
    subject(:pausable) do
      described_class.new(window, state_slots: nil, state_pictures: nil, preferences: nil, entries: [])
    end

    let(:window) { instance_double(Ruby::Gbc::Frontends::Window, buttons: 0, play: nil) }

    it 'hands the sound over' do
      pausable.play([1, 2])

      expect(window).to have_received(:play).with([1, 2]).once
    end
  end
end

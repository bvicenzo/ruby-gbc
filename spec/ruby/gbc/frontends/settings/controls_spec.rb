# frozen_string_literal: true

require 'ruby/gbc/command_line'
require 'ruby/gbc/frontends/settings'

RSpec.describe Ruby::Gbc::Frontends::Settings::Controls do
  describe '#choice' do
    subject(:controls) { described_class.new(preferences:, window:, presses:) }

    # A is another key than at first.
    let(:config) { Ruby::Gbc::Frontends::Config.new.bind(:keys, :a, 'k') }
    let(:preferences) { instance_double(Ruby::Gbc::CommandLine::Preferences, config:, 'config=': nil) }
    let(:window) { instance_double(Ruby::Gbc::Frontends::Window, pressed_inputs: [], buttons: 0) }
    let(:presses) { Ruby::Gbc::Frontends::Screens::ButtonPresses.new }

    context 'when B is pressed' do
      it('goes back') { expect(controls.choice(Ruby::Gbc::Joypad::B)).to eq(:back) }
    end

    context 'when Select is pressed' do
      it 'brings back what the action had' do
        controls.choice(Ruby::Gbc::Joypad::SELECT)

        expect(preferences).to have_received(:config=).with(Ruby::Gbc::Frontends::Config.new).once
      end
    end

    context 'when what opens the menu is chosen' do
      before { 19.times { controls.choice(Ruby::Gbc::Joypad::DOWN) } }

      it 'changes nothing, because it is the way out', :aggregate_failures do
        expect(WrittenText.rows_of(controls.picture)).to include(25 => '  ▶MENU           ESCAPE')
        [Ruby::Gbc::Joypad::A, Ruby::Gbc::Joypad::SELECT].each { |button| controls.choice(button) }

        expect(controls).not_to be_listening
        expect(preferences).not_to have_received(:config=)
      end
    end

    context 'when all is to be reset' do
      it 'brings back what every action had' do
        21.times { controls.choice(Ruby::Gbc::Joypad::DOWN) }
        controls.choice(Ruby::Gbc::Joypad::A)

        expect(preferences).to have_received(:config=).with(Ruby::Gbc::Frontends::Config.new).once
      end
    end

    context 'when an action is chosen' do
      before { controls.choice(Ruby::Gbc::Joypad::A) }

      it 'waits for a key, and says for how long', :aggregate_failures do
        expect(controls).to be_listening
        expect(WrittenText.rows_of(controls.picture)).to include(
          29 => '            PRESS A KEY FOR',
          30 => '                 A (5)',
          33 => '           STOP: ESCAPE, L+R'
        )
      end

      it 'takes the key from the action that had it, and says so', :aggregate_failures do
        allow(preferences).to receive(:config=) { |config| allow(preferences).to receive(:config).and_return(config) }
        allow(window).to receive(:pressed_inputs).with(:keys).and_return(%w[z])
        controls.choice(0)

        expect(controls).not_to be_listening
        expect(preferences).to have_received(:config=).with(config.bind(:keys, :a, 'z')).once
        expect(WrittenText.rows_of(controls.picture)).to include(
          29 => '                WAS OF B',
          30 => '                  B: K'
        )
      end

      it 'says when the action that had the key is left with nothing' do
        allow(preferences).to receive(:config=) { |config| allow(preferences).to receive(:config).and_return(config) }
        allow(window).to receive(:pressed_inputs).with(:keys).and_return(%w[m])
        controls.choice(0)

        expect(WrittenText.rows_of(controls.picture)).to include(
          29 => '              WAS OF MUTE',
          30 => '             MUTE: NOTHING'
        )
      end

      it 'says nothing of a key that nobody had' do
        allow(window).to receive(:pressed_inputs).with(:keys).and_return(%w[space])
        controls.choice(0)

        expect(WrittenText.rows_of(controls.picture)).to include(29 => '                   K', 30 => '')
      end

      # Space is A from now on, and it is held.
      it 'does not take the new key for a press of what it does now' do
        allow(window).to receive(:pressed_inputs).with(:keys).and_return(%w[space])
        allow(window).to receive(:buttons).and_return(Ruby::Gbc::Joypad::A)
        controls.choice(0)

        expect(presses.pressed(Ruby::Gbc::Joypad::A)).to eq(0)
      end

      it 'does not hear what opens the menu' do
        allow(window).to receive(:pressed_inputs).with(:keys).and_return(%w[escape])
        controls.choice(0)

        expect(controls).to be_listening
      end

      it 'leaves it as it is after five seconds with no key', :aggregate_failures do
        300.times { controls.choice(0) }

        expect(controls).not_to be_listening
        expect(preferences).not_to have_received(:config=)
      end

      it 'leaves it as it is when it is told to stop' do
        controls.stop_listening

        expect(controls).not_to be_listening
      end
    end

    context 'when an action with no key asks for the only one of a button of the console' do
      before do
        20.times { controls.choice(Ruby::Gbc::Joypad::DOWN) }
        controls.choice(Ruby::Gbc::Joypad::A)
        allow(window).to receive(:pressed_inputs).with(:keys).and_return(%w[z])
      end

      it 'says that it stays there' do
        controls.choice(0)

        expect(WrittenText.rows_of(controls.picture)).to include(
          29 => '             Z IS ALL THAT',
          30 => '                 B HAS'
        )
      end
    end

    context 'when it is the turn of the gamepad' do
      before { [Ruby::Gbc::Joypad::RIGHT, Ruby::Gbc::Joypad::A].each { |button| controls.choice(button) } }

      it 'waits for a button of it' do
        allow(window).to receive(:pressed_inputs).with(:gamepad_buttons).and_return(%w[left_trigger_1])
        controls.choice(0)

        expect(preferences)
          .to have_received(:config=).with(config.bind(:gamepad_buttons, :a, 'left_trigger_1')).once
      end
    end
  end

  describe '#picture' do
    subject(:controls) { described_class.new(preferences:, window: nil, presses: nil) }

    context 'when it starts' do
      let(:preferences) do
        instance_double(Ruby::Gbc::CommandLine::Preferences, config: Ruby::Gbc::Frontends::Config.new)
      end

      it 'has the keys of all the actions, and what brings them all back' do
        expect(WrittenText.rows_of(controls.picture)).to include(
          2 => '                CONTROLS',
          4 => '          [KEYBOARD]  GAMEPAD',
          6 => '  ▶A              X',
          8 => '   SELECT         RIGHT SHIFT',
          25 => '   MENU           ESCAPE',
          27 => '   RESET ALL'
        )
      end
    end

    context 'when it shows the gamepad' do
      let(:preferences) do
        instance_double(Ruby::Gbc::CommandLine::Preferences, config: Ruby::Gbc::Frontends::Config.new)
      end

      it 'has the buttons of each action' do
        controls.choice(Ruby::Gbc::Joypad::RIGHT)

        expect(WrittenText.rows_of(controls.picture))
          .to include(4 => '           KEYBOARD  [GAMEPAD]', 10 => '   UP             UP, STICK UP')
      end
    end

    context 'when an action has more than fits in its row' do
      let(:preferences) do
        names = { key_names: %w[space left_control right_control], gamepad_button_names: [] }
        text = "keys:\n  a: [space, left_control, right_control]\n"
        config = Ruby::Gbc::Frontends::Config.parse(text, **names)
        instance_double(Ruby::Gbc::CommandLine::Preferences, config:)
      end

      it 'has all of it below' do
        expect(WrittenText.rows_of(controls.picture)).to include(
          6 => '  ▶A              SPACE, LEFT CONTROL,',
          29 => '   SPACE, LEFT CONTROL, RIGHT CONTROL'
        )
      end
    end

    context 'when the last entry is in focus' do
      let(:preferences) do
        instance_double(Ruby::Gbc::CommandLine::Preferences, config: Ruby::Gbc::Frontends::Config.new)
      end

      it 'is the one that brings back everything' do
        21.times { controls.choice(Ruby::Gbc::Joypad::DOWN) }

        expect(WrittenText.rows_of(controls.picture)).to include(6 => '   A              X', 27 => '  ▶RESET ALL')
      end
    end
  end
end

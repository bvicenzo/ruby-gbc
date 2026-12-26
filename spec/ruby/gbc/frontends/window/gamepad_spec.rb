# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/config'
require 'ruby/gbc/frontends/window'

# The gamepad is simulated inside raylib, and the window is hidden.
RSpec.describe Ruby::Gbc::Frontends::Window::Gamepad do
  describe '.names' do
    it 'has every button of the defaults, and the sides of the stick' do
      expect(described_class.names).to include(*Ruby::Gbc::Frontends::Config::DEFAULT_GAMEPAD_BUTTONS.values.flatten)
    end
  end

  describe '#held?', :window do
    subject(:gamepad) { described_class.new }

    let(:window) { Ruby::Gbc::Frontends::Window.new(scale: 1, hidden: true) }

    before { window }

    after { window.close }

    # As when somebody pulls out the cable: raylib still has the button as it was.
    context 'when the gamepad went away with a button and the stick held' do
      before do
        SimulatedGamepad.connect
        SimulatedGamepad.hold('GAMEPAD_BUTTON_LEFT_FACE_UP')
        SimulatedGamepad.push_stick('GAMEPAD_AXIS_LEFT_X', 0.9)
        SimulatedGamepad.disconnect
      end

      it 'holds nothing', :aggregate_failures do
        expect(gamepad).not_to be_held('left_face_up')
        expect(gamepad).not_to be_held('left_stick_right')
      end
    end

    context 'when the gamepad is there, and a button is held' do
      before do
        SimulatedGamepad.connect
        SimulatedGamepad.hold('GAMEPAD_BUTTON_LEFT_FACE_UP')
      end

      it 'is that button, and not another', :aggregate_failures do
        expect(gamepad).to be_held('left_face_up')
        expect(gamepad).not_to be_held('left_face_down')
      end
    end

    context 'when L is held, and R is not' do
      before do
        SimulatedGamepad.connect
        SimulatedGamepad.hold('GAMEPAD_BUTTON_LEFT_TRIGGER_1')
      end

      it('does not hold both') { expect(gamepad).not_to be_held('both_triggers_1') }
    end

    context 'when L and R are held' do
      before do
        SimulatedGamepad.connect
        %w[LEFT RIGHT].each { |side| SimulatedGamepad.hold("GAMEPAD_BUTTON_#{side}_TRIGGER_1") }
      end

      it('holds both') { expect(gamepad).to be_held('both_triggers_1') }
    end

    # Something else took the first number.
    context 'when a button of the second gamepad is held' do
      before do
        SimulatedGamepad.connect(0)
        SimulatedGamepad.connect(1)
        SimulatedGamepad.hold('GAMEPAD_BUTTON_LEFT_FACE_UP', number: 1)
      end

      it { expect(gamepad).to be_held('left_face_up') }
    end

    context 'when the gamepad is there, and the stick is half of the way to the right' do
      before do
        SimulatedGamepad.connect
        SimulatedGamepad.push_stick('GAMEPAD_AXIS_LEFT_X', 0.5)
      end

      it('is still at rest') { expect(gamepad).not_to be_held('left_stick_right') }
    end

    context 'when the gamepad is there, and the stick is farther than that to the right' do
      before do
        SimulatedGamepad.connect
        SimulatedGamepad.push_stick('GAMEPAD_AXIS_LEFT_X', 0.51)
      end

      it 'is that side, and no other', :aggregate_failures do
        expect(gamepad).to be_held('left_stick_right')
        expect(gamepad).not_to be_held('left_stick_left')
        expect(gamepad).not_to be_held('left_stick_down')
      end
    end

    # raylib has up as the negative side.
    context 'when the gamepad is there, and the stick is up' do
      before do
        SimulatedGamepad.connect
        SimulatedGamepad.push_stick('GAMEPAD_AXIS_LEFT_Y', -1.0)
      end

      it { expect(gamepad).to be_held('left_stick_up') }
    end
  end

  describe '#pressed?', :window do
    subject(:gamepad) { described_class.new }

    let(:window) { Ruby::Gbc::Frontends::Window.new(scale: 1, hidden: true) }

    before do
      window
      SimulatedGamepad.connect
    end

    after { window.close }

    context 'when L and R stay held' do
      before { %w[LEFT RIGHT].each { |side| SimulatedGamepad.hold("GAMEPAD_BUTTON_#{side}_TRIGGER_1") } }

      it 'presses both together once' do
        expect(Array.new(3) { gamepad.pressed?('both_triggers_1') }).to eq([true, false, false])
      end
    end

    # `save_state: left_trigger_1` should not save when who plays only wants the menu.
    context 'when L goes down first, then R, and both are let go' do
      it 'presses neither alone', :aggregate_failures do
        SimulatedGamepad.hold('GAMEPAD_BUTTON_LEFT_TRIGGER_1')
        expect(%w[left_trigger_1 right_trigger_1].map { |name| gamepad.pressed?(name) }).to eq([false, false])

        SimulatedGamepad.hold('GAMEPAD_BUTTON_RIGHT_TRIGGER_1')
        expect(%w[left_trigger_1 right_trigger_1].map { |name| gamepad.pressed?(name) }).to eq([false, false])

        SimulatedGamepad.release('GAMEPAD_BUTTON_RIGHT_TRIGGER_1')
        expect(%w[left_trigger_1 right_trigger_1].map { |name| gamepad.pressed?(name) }).to eq([false, false])

        SimulatedGamepad.release('GAMEPAD_BUTTON_LEFT_TRIGGER_1')
        expect(%w[left_trigger_1 right_trigger_1].map { |name| gamepad.pressed?(name) }).to eq([false, false])
      end
    end

    context 'when L alone is held and let go' do
      it 'is pressed once, when it is let go', :aggregate_failures do
        SimulatedGamepad.hold('GAMEPAD_BUTTON_LEFT_TRIGGER_1')
        expect(gamepad).not_to be_pressed('left_trigger_1')

        SimulatedGamepad.release('GAMEPAD_BUTTON_LEFT_TRIGGER_1')
        expect(Array.new(2) { gamepad.pressed?('left_trigger_1') }).to eq([true, false])
      end
    end

    context 'when the gamepad is pulled out with L held' do
      it 'is not pressed, then or later', :aggregate_failures do
        SimulatedGamepad.hold('GAMEPAD_BUTTON_LEFT_TRIGGER_1')
        gamepad.pressed?('left_trigger_1')
        SimulatedGamepad.disconnect
        expect(gamepad).not_to be_pressed('left_trigger_1')

        SimulatedGamepad.connect
        SimulatedGamepad.release('GAMEPAD_BUTTON_LEFT_TRIGGER_1')
        expect(gamepad).not_to be_pressed('left_trigger_1')
      end
    end

    context 'when the button went down in this frame' do
      before { SimulatedGamepad.hold('GAMEPAD_BUTTON_MIDDLE') }

      it { expect(gamepad).to be_pressed('middle') }
    end

    context 'when no button is held' do
      it { expect(gamepad).not_to be_pressed('middle') }
    end

    context 'when the gamepad is pulled out with the stick on one side, and comes back like that' do
      it 'is not pressed again', :aggregate_failures do
        SimulatedGamepad.push_stick('GAMEPAD_AXIS_LEFT_X', -1.0)
        expect(gamepad).to be_pressed('left_stick_left')

        SimulatedGamepad.disconnect
        expect(gamepad).not_to be_pressed('left_stick_left')

        SimulatedGamepad.connect
        expect(gamepad).not_to be_pressed('left_stick_left')
      end
    end

    context 'when the stick stays on one side, goes back, and comes again' do
      it 'is pressed once each time', :aggregate_failures do
        SimulatedGamepad.push_stick('GAMEPAD_AXIS_LEFT_X', -1.0)
        expect(Array.new(3) { gamepad.pressed?('left_stick_left') }).to eq([true, false, false])

        SimulatedGamepad.push_stick('GAMEPAD_AXIS_LEFT_X', 0.0)
        expect(gamepad).not_to be_pressed('left_stick_left')

        SimulatedGamepad.push_stick('GAMEPAD_AXIS_LEFT_X', -1.0)
        expect(gamepad).to be_pressed('left_stick_left')
      end
    end
  end
end

# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/config'
require 'ruby/gbc/frontends/window'

# The numbers are those of KeyboardKey and GamepadButton in raylib.h
# (https://github.com/raysan5/raylib/blob/e9ada7551588220bfa2ad18e85a48e162b897138/src/raylib.h).
RSpec.describe Ruby::Gbc::Frontends::Window::InputNames do
  describe '.keys' do
    it 'has the keys of raylib by their names, but not the one that is no key', :aggregate_failures do
      expect(described_class.keys).to include('space' => 32, 'a' => 65, 'right_shift' => 344)
      expect(described_class.keys).not_to include('null')
    end

    it 'has none of the keys of a telephone' do
      expect(described_class.keys).not_to include('back', 'menu', 'volume_up', 'volume_down')
    end

    it 'has every key of the defaults' do
      expect(described_class.keys).to include(*Ruby::Gbc::Frontends::Config::DEFAULT_KEYS.values.flatten)
    end
  end

  describe '.gamepad_buttons' do
    it 'has the buttons of raylib by their names, but not the one that is no button', :aggregate_failures do
      expect(described_class.gamepad_buttons).to include('left_face_up' => 1, 'right_face_down' => 7)
      expect(described_class.gamepad_buttons).not_to include('unknown')
    end
  end
end

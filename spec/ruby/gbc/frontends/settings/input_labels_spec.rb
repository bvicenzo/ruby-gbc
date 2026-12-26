# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/settings'
require 'ruby/gbc/frontends/window'

RSpec.describe Ruby::Gbc::Frontends::Settings::InputLabels do
  describe '.of' do
    context 'when it is a key' do
      it('has the name of raylib') { expect(described_class.of('right_shift')).to eq('RIGHT SHIFT') }
    end

    context 'when it is a button of a gamepad' do
      it('has what is written on it') { expect(described_class.of('right_face_right')).to eq('A') }
    end
  end

  describe 'GAMEPAD_BUTTONS' do
    it 'has all of them' do
      expect(described_class::GAMEPAD_BUTTONS.keys).to match_array(Ruby::Gbc::Frontends::Window::Gamepad.names)
    end
  end
end

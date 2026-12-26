# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/window'

# The keys are simulated inside raylib, and the window is hidden.
RSpec.describe Ruby::Gbc::Frontends::Window::Keyboard, :window do
  describe '#held?' do
    subject(:keyboard) { described_class.new }

    let(:window) { Ruby::Gbc::Frontends::Window.new(screenshots: nil, scale: 1, hidden: true) }

    before { window }

    after { window.close }

    context 'when the key is up' do
      it { expect(keyboard).not_to be_held('space') }
    end

    context 'when the key is down' do
      before { SimulatedKeyboard.hold('KEY_SPACE') }

      it('is that key, and not another', :aggregate_failures) do
        expect(keyboard).to be_held('space')
        expect(keyboard).not_to be_held('x')
      end
    end
  end

  describe '#pressed?' do
    subject(:keyboard) { described_class.new }

    let(:window) { Ruby::Gbc::Frontends::Window.new(screenshots: nil, scale: 1, hidden: true) }

    before { window }

    after { window.close }

    context 'when the key went down in this frame' do
      before { SimulatedKeyboard.hold('KEY_SPACE') }

      it { expect(keyboard).to be_pressed('space') }
    end

    context 'when the key is down since another frame' do
      before do
        SimulatedKeyboard.hold('KEY_SPACE')
        Raylib.PollInputEvents
      end

      it { expect(keyboard).not_to be_pressed('space') }
    end
  end
end

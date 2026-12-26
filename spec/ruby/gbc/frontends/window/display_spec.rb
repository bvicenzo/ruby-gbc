# frozen_string_literal: true

require 'ruby/gbc/frontends/window'

# What it does when it opens is told with the window (spec/ruby/gbc/frontends/window_spec.rb).
RSpec.describe Ruby::Gbc::Frontends::Window::Display, :window do
  describe '#full_screen=' do
    subject(:display) { described_class.new(scale: 1) }

    before do
      Ruby::Gbc::Frontends::Window::Library.load
      allow(Raylib).to receive(:ToggleBorderlessWindowed) { full_screen.toggle }
      allow(Raylib).to receive(:IsWindowState) { |flag| full_screen.state?(flag) }
      allow(Raylib).to receive(:SetWindowSize).and_call_original
      allow(Raylib).to receive(:HideCursor).and_call_original
      allow(Raylib).to receive(:ShowCursor).and_call_original
    end

    after { display.close }

    context 'when it is as it was asked to be' do
      let(:full_screen) { FakeFullScreen.new }

      it 'does nothing' do
        display.full_screen = false

        expect(Raylib).not_to have_received(:ToggleBorderlessWindowed)
      end
    end

    context 'when the system does not let it' do
      let(:full_screen) { FakeFullScreen.new(refusing: true) }

      it 'stays a window, with the mouse pointer', :aggregate_failures do
        display.full_screen = true

        expect(display).not_to be_full_screen
        expect(Raylib).not_to have_received(:HideCursor)
      end
    end

    context 'when it fills the monitor' do
      let(:full_screen) { FakeFullScreen.new }

      it 'hides the mouse pointer', :aggregate_failures do
        display.full_screen = true

        expect(display).to be_full_screen
        expect(Raylib).to have_received(:HideCursor).once
      end
    end

    context 'when it goes back to a window' do
      let(:full_screen) { FakeFullScreen.new }

      it 'shows the pointer, and leaves the size to raylib, which brings it back', :aggregate_failures do
        [true, false].each { |wanted| display.full_screen = wanted }

        expect(display).not_to be_full_screen
        expect(Raylib).to have_received(:ShowCursor).once
        expect(Raylib).not_to have_received(:SetWindowSize)
      end

      it 'takes the scale that was chosen meanwhile, and not before', :aggregate_failures do
        display.full_screen = true
        display.scale = 2
        expect(Raylib).not_to have_received(:SetWindowSize)
        display.full_screen = false

        expect(Raylib).to have_received(:SetWindowSize).with(320, 288).once
      end
    end
  end

  describe '#placement' do
    subject(:display) { described_class.new(scale: 2) }

    before { Ruby::Gbc::Frontends::Window::Library.load }

    after { display.close }

    context 'when the window has the size that it asked for' do
      it { expect(display.placement).to have_attributes(left: 0, top: 0, width: 320, height: 288) }
    end

    # raylib then gives the size that was asked for as that of the screen.
    context 'when the system refused the size that was asked for' do
      before { allow(Raylib).to receive_messages(GetScreenWidth: 800, GetScreenHeight: 720) }

      it('is by the size that it has') do
        expect(display.placement).to have_attributes(left: 0, top: 0, width: 320, height: 288)
      end
    end

    # As when it fills the monitor, or when a desktop puts the windows side by side.
    context 'when the system gave it another' do
      before { allow(Raylib).to receive_messages(GetRenderWidth: 1920, GetRenderHeight: 1080) }

      it('is as large as it can be there') do
        expect(display.placement).to have_attributes(left: 360, top: 0, width: 1200, height: 1080)
      end
    end

    context 'when it is to fit in another way' do
      before { allow(Raylib).to receive_messages(GetRenderWidth: 1920, GetRenderHeight: 1080) }

      it 'does' do
        display.fit = 'stretch'

        expect(display.placement).to have_attributes(left: 0, top: 0, width: 1920, height: 1080)
      end
    end
  end
end

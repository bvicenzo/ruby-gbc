# frozen_string_literal: true

require 'chunky_png'
require 'open3'
require 'ruby/gbc/frontends/png'
require 'ruby/gbc/frontends/screenshots'
require 'ruby/gbc/frontends/window'
require 'ruby/gbc/saves'
require 'stringio'

# The keys are simulated inside raylib, and the window is hidden.
RSpec.describe Ruby::Gbc::Frontends::Window, :window do
  describe '.new' do
    context 'when there is no display' do
      let(:program) { 'Ruby::Gbc::Frontends::Window.new' }

      it 'raises NotAvailable', :aggregate_failures do
        no_display = { 'DISPLAY' => nil, 'WAYLAND_DISPLAY' => nil }
        libraries = %w[-Ilib -rruby/gbc -rruby/gbc/frontends/window]
        output, status = Open3.capture2e(no_display, 'ruby', *libraries, '-e', program)

        expect(output).to include('no window could be opened', 'Window::NotAvailable')
        expect(status.exitstatus).to eq(1)
      end
    end

    context 'when it fails after the window is open' do
      before { allow(described_class::Picture).to receive(:new).and_raise(Interrupt) }

      it 'closes the window, and lets the error go on', :aggregate_failures do
        expect { described_class.new(hidden: true) }.to raise_error(Interrupt)
        expect(Raylib.IsWindowReady).to be(false)
      end
    end

    # raylib would stop until the window comes back, deaf even to Ctrl+C.
    context 'when the window is minimised later on' do
      after { Raylib.CloseWindow }

      it 'goes on running' do
        described_class.new(hidden: true)

        expect(Raylib.IsWindowState(Raylib::FLAG_WINDOW_ALWAYS_RUN)).to be(true)
      end
    end

    context 'when there is a display' do
      before do
        described_class::Library.load
        # So that no window jumps in front of who runs the specs.
        allow(Raylib).to receive(:ClearWindowState)
      end

      after { Raylib.CloseWindow }

      it 'shows the window' do
        described_class.new

        expect(Raylib).to have_received(:ClearWindowState).with(Raylib::FLAG_WINDOW_HIDDEN)
      end
    end
  end

  describe '#scale' do
    subject(:window) { described_class.new(scale:, hidden: true) }

    after { window.close }

    context 'when the monitor has no room for the one that was asked for' do
      let(:scale) { 1000 }

      it 'is the largest that fits, and so is the window', :aggregate_failures do
        expect(window.scale).to be_between(1, 999)
        expect(Raylib.GetScreenWidth).to eq(160 * window.scale)
      end
    end

    context 'when the monitor is small' do
      let(:scale) { 9 }

      before do
        described_class::Library.load
        allow(Raylib).to receive_messages(GetMonitorWidth: 1000, GetMonitorHeight: 600)
      end

      it('is the largest that fits') { expect(window.scale).to eq(4) }
    end

    context 'when the monitor has room for it' do
      let(:scale) { 2 }

      it 'is that one, and so is the window', :aggregate_failures do
        expect(window.scale).to eq(2)
        expect([Raylib.GetScreenWidth, Raylib.GetScreenHeight]).to eq([320, 288])
      end
    end
  end

  describe '#show_game' do
    subject(:window) { described_class.new(scale: 1, hidden: true) }

    after { window.close }

    # F leaves no text over the picture. The window has to be open to hear it.
    before do
      window
      SimulatedKeyboard.hold('KEY_F')
    end

    context 'when the colours are not corrected' do
      it 'shows the pictures as the game has them' do
        window.show_game(screenshots: nil, state_slots: nil)
        rows = DrawnPixels.new(width: 160, height: 144).rows { window.present([0x7C00] * 23_040) }

        expect(rows).to eq([[[0, 0, 255]] * 160] * 144)
      end
    end

    context 'when the colours should be corrected, but the game has the greys of the original' do
      it 'shows the pictures as the game has them' do
        window.colour_correction = true
        window.show_game(screenshots: nil, state_slots: nil)
        rows = DrawnPixels.new(width: 160, height: 144).rows { window.present([0x7C00] * 23_040) }

        expect(rows).to eq([[[0, 0, 255]] * 160] * 144)
      end
    end

    context 'when the colours of a game of the Color should be corrected' do
      # Blue, which is less pure on the screen of the Color.
      it 'shows the pictures as the screen of the Color does' do
        window.show_game(screenshots: nil, state_slots: nil, of_the_color: true)
        window.colour_correction = true
        rows = DrawnPixels.new(width: 160, height: 144).rows { window.present([0x7C00] * 23_040) }

        expect(rows).to eq([[[0, 107, 255]] * 160] * 144)
      end
    end

    context 'when who played wanted out of the game before' do
      let(:quit_with_q) { { **Ruby::Gbc::Frontends::Config::DEFAULT_KEYS, quit: %w[q] } }

      it 'is not closed any more' do
        window.follow(Ruby::Gbc::Frontends::Config.new(keys: quit_with_q))
        SimulatedKeyboard.hold('KEY_Q')
        window.present([0] * 23_040)
        window.show_game(screenshots: nil, state_slots: nil)

        expect(window).not_to be_closed
      end
    end
  end

  describe '#show_menu' do
    subject(:window) { described_class.new(scale: 1, hidden: true) }

    before { window.show_game(screenshots: nil, state_slots: nil, of_the_color: true) }

    after { window.close }

    it 'leaves the pause of the game behind', :aggregate_failures do
      SimulatedKeyboard.hold('KEY_P')
      window.present([0] * 23_040)
      expect(window).to be_paused

      window.show_menu
      expect(window).not_to be_paused
    end

    it 'shows the colours as they are, whatever the game had' do
      window.colour_correction = true
      window.show_menu
      rows = DrawnPixels.new(width: 160, height: 144).rows { window.present_menu([0x7C00] * 23_040) }

      expect(rows).to eq([[[0, 0, 255]] * 160] * 144)
    end
  end

  describe '#present_menu' do
    subject(:window) { described_class.new(sound:, monitor_awake:, scale: 1, hidden: true) }

    let(:sound) { instance_double(described_class::SoundStream, room?: true, submit: nil, 'gain=': nil) }
    let(:monitor_awake) { instance_double(Ruby::Gbc::Frontends::MonitorAwake, playing: nil) }
    let(:screenshots) { instance_double(Ruby::Gbc::Frontends::Screenshots, save: 'red.png') }
    let(:state_slots) { instance_double(Ruby::Gbc::Saves::StateSlots, save: 'saved') }

    before { window.show_game(screenshots:, state_slots:) }

    after { window.close }

    it 'gives the sound card silence, which is what makes it wait' do
      window.present_menu([0] * 23_040)

      expect(sound).to have_received(:submit).with(all(eq(0))).at_least(:once)
    end

    it 'lets the monitor turn off, even with the focus' do
      allow(Raylib).to receive(:IsWindowFocused).and_return(true)
      window.present_menu(Array.new(23_040, 0))

      expect(monitor_awake).to have_received(:playing).with(false).once
    end

    it 'does nothing of what is asked for the game', :aggregate_failures do
      %w[KEY_S KEY_F5 KEY_P].each { |key| SimulatedKeyboard.hold(key) }
      window.present_menu([0] * 23_040)

      expect(screenshots).not_to have_received(:save)
      expect(state_slots).not_to have_received(:save)
      expect(window).not_to be_paused
    end

    it 'takes the sound away when asked' do
      SimulatedKeyboard.hold('KEY_M')
      window.present_menu([0] * 23_040)

      expect(sound).to have_received(:gain=).with(0.0).once
    end

    it 'changes the volume when asked, and says so', :aggregate_failures do
      allow(Raylib).to receive(:DrawText).and_call_original
      SimulatedKeyboard.hold('KEY_MINUS')
      window.present_menu([0] * 23_040)

      expect(window.volume.percent).to eq(90)
      expect(Raylib).to have_received(:DrawText).with(/90%/, any_args)
    end

    # A menu that waits for a key would otherwise do what that key does now.
    it 'hears only the way into the menu while it listens', :aggregate_failures do
      %w[KEY_M KEY_ESCAPE].each { |key| SimulatedKeyboard.hold(key) }
      window.present_menu([0] * 23_040, listening: true)

      expect(window.volume.muted).to be(false)
      expect(window).to be_menu_asked
    end

    it 'makes no gaps in the sound of the game that comes next' do
      # The card that this sound stands for always has room, so every chunk after the first is a gap.
      3.times { window.present_menu([0] * 23_040) }
      allow(Raylib).to receive(:DrawText).and_call_original
      window.show_game(screenshots:, state_slots:)
      window.present([0] * 23_040)

      expect(Raylib).not_to have_received(:DrawText).with(/gaps/, any_args)
    end

    # The sides of a stick are remembered by us, and not by raylib. One that is held since the menu is no new push.
    it 'still follows the actions of the game, so that none happens when one goes on' do
      names = { key_names: [], gamepad_button_names: %w[left_stick_down] }
      window.follow(Ruby::Gbc::Frontends::Config.parse("gamepad:\n  save_state: left_stick_down\n", **names))
      SimulatedGamepad.connect
      SimulatedGamepad.push_stick('GAMEPAD_AXIS_LEFT_Y', 1.0)
      window.present_menu([0] * 23_040)
      # At the end of a frame raylib reads the devices of the computer, which hold nothing.
      SimulatedGamepad.connect
      SimulatedGamepad.push_stick('GAMEPAD_AXIS_LEFT_Y', 1.0)
      window.present([0] * 23_040)

      expect(state_slots).not_to have_received(:save)
    end
  end

  describe '#menu_asked?' do
    subject(:window) { described_class.new(scale: 1, hidden: true) }

    before { window.show_game(screenshots: nil, state_slots: nil) }

    after { window.close }

    context 'when nobody asked for it' do
      it('is not') { expect(window).not_to be_menu_asked }
    end

    context 'when Escape is pressed in a game' do
      it 'is, until the next frame', :aggregate_failures do
        SimulatedKeyboard.hold('KEY_ESCAPE')
        window.present([0] * 23_040)
        expect(window).to be_menu_asked

        SimulatedKeyboard.hold('KEY_ESCAPE')
        window.present([0] * 23_040)
        expect(window).not_to be_menu_asked
      end
    end

    context 'when Escape is pressed in a menu' do
      it 'is too, to close it' do
        SimulatedKeyboard.hold('KEY_ESCAPE')
        window.present_menu([0] * 23_040)

        expect(window).to be_menu_asked
      end
    end

    context 'when another game starts after it was asked for' do
      it 'is not any more' do
        SimulatedKeyboard.hold('KEY_ESCAPE')
        window.present([0] * 23_040)
        window.show_game(screenshots: nil, state_slots: nil)

        expect(window).not_to be_menu_asked
      end
    end
  end

  describe '#volume=' do
    context 'when there is no sound card' do
      subject(:window) { described_class.new(scale: 1, hidden: true) }

      after { window.close }

      it 'keeps it' do
        window.volume = Ruby::Gbc::Frontends::Volume.new(percent: 50)

        expect(window.volume.percent).to eq(50)
      end
    end

    context 'when there is one' do
      subject(:window) { described_class.new(sound:, scale: 1, hidden: true) }

      let(:sound) { instance_double(described_class::SoundStream, 'gain=': nil) }

      after { window.close }

      it 'tells it' do
        window.volume = Ruby::Gbc::Frontends::Volume.new(percent: 50)

        expect(sound).to have_received(:gain=).with(0.25)
      end
    end
  end

  describe '#scale=' do
    subject(:window) { described_class.new(scale: 1, hidden: true) }

    after { window.close }

    context 'when it fits the monitor' do
      it 'changes the size of the window', :aggregate_failures do
        window.scale = 2

        expect(window.scale).to eq(2)
        expect([Raylib.GetScreenWidth, Raylib.GetScreenHeight]).to eq([320, 288])
      end
    end

    context 'when it does not' do
      it 'has the largest that does' do
        window.scale = 48

        expect(window.scale).to eq(window.largest_scale)
      end
    end
  end

  describe '#pressed_inputs' do
    subject(:window) { described_class.new(scale: 1, hidden: true) }

    before { window }

    after { window.close }

    context 'when nothing is pressed' do
      it { expect(window.pressed_inputs(:keys)).to be_empty }
    end

    context 'when a key is' do
      before { SimulatedKeyboard.hold('KEY_K') }

      it('has its name') { expect(window.pressed_inputs(:keys)).to eq(%w[k]) }
    end

    context 'when a button of a gamepad is' do
      before do
        SimulatedGamepad.connect
        SimulatedGamepad.hold('GAMEPAD_BUTTON_MIDDLE')
      end

      it('has its name') { expect(window.pressed_inputs(:gamepad_buttons)).to eq(%w[middle]) }
    end
  end

  describe '#go_on' do
    subject(:window) { described_class.new(scale: 1, hidden: true) }

    after { window.close }

    it 'ends the pause' do
      window.show_game(screenshots: nil, state_slots: nil)
      SimulatedKeyboard.hold('KEY_P')
      window.present([0] * 23_040)

      expect { window.go_on }.to change(window, :paused?).from(true).to(false)
    end
  end

  describe '#shut' do
    subject(:window) { described_class.new(hidden: true) }

    after { window.close }

    it 'counts as if somebody closed the window', :aggregate_failures do
      window.shut

      expect(window).to be_shut
      expect(window).to be_closed
    end
  end

  describe '#say' do
    subject(:window) { described_class.new(scale: 2, hidden: true) }

    before do
      window
      allow(Raylib).to receive(:DrawText).and_call_original
    end

    after { window.close }

    it 'shows the sentence' do
      window.say('no such game')
      window.present([0] * 23_040)

      expect(Raylib).to have_received(:DrawText).with('no such game', any_args)
    end

    it 'shows it even in a window too narrow for a letter' do
      allow(Raylib).to receive_messages(GetRenderWidth: 16, GetRenderHeight: 500)
      window.say('SAVED')

      expect { window.present_menu(Array.new(23_040, 0)) }.not_to raise_error
    end

    it 'breaks what is wider than the window into rows', :aggregate_failures do
      window.say('only a game of the original has palettes to choose')
      rows = []
      allow(Raylib).to receive(:DrawText) { |text, _left, top| rows << [text, top] }
      window.present_menu([0] * 23_040)

      expect(rows.map(&:first).join(' ')).to eq('only a game of the original has palettes to choose')
      expect(rows.map { |text, _top| Raylib.MeasureText(text, 20) }).to all(be <= 304)
      expect(rows.map(&:last)).to eq(Array.new(rows.size) { |row| 28 + (row * 20) })
    end
  end

  describe '#shut?' do
    subject(:window) { described_class.new(hidden: true) }

    before { window }

    after { window.close }

    context 'when the key to leave was pressed' do
      it 'is not, because the window can show something else' do
        names = { key_names: %w[q], gamepad_button_names: [] }
        window.follow(Ruby::Gbc::Frontends::Config.parse("keys:\n  quit: q\n", **names))
        SimulatedKeyboard.hold('KEY_Q')
        window.present([0] * 23_040)

        expect(window).not_to be_shut
      end
    end

    context 'when the system asked the window to close, and raylib said it once' do
      before { allow(Raylib).to receive(:WindowShouldClose).and_return(true, false) }

      it('is, from then on') { expect(Array.new(3) { window.shut? }).to eq([true, true, true]) }
    end
  end

  describe '#closed?' do
    subject(:window) { described_class.new(hidden: true) }

    before { window }

    after { window.close }

    context 'when the window is open' do
      it { expect(window).not_to be_closed }
    end

    context 'when the system asks the window to close' do
      before { allow(Raylib).to receive(:WindowShouldClose).and_return(true) }

      it { expect(window).to be_closed }
    end
  end

  describe '#buttons' do
    subject(:window) { described_class.new(hidden: true) }

    before { window }

    after { window.close }

    context 'when no key is held' do
      it { expect(window.buttons).to eq(0) }
    end

    context 'when the keys of two buttons are held' do
      before { %w[KEY_X KEY_LEFT].each { |key| SimulatedKeyboard.hold(key) } }

      it('is both') { expect(window.buttons).to eq(Ruby::Gbc::Joypad::A | Ruby::Gbc::Joypad::LEFT) }
    end

    context 'when the key was released' do
      before do
        SimulatedKeyboard.hold('KEY_X')
        SimulatedKeyboard.release('KEY_X')
      end

      it { expect(window.buttons).to eq(0) }
    end

    context 'when a key and a gamepad button are held' do
      before do
        SimulatedKeyboard.hold('KEY_X')
        SimulatedGamepad.connect
        SimulatedGamepad.hold('GAMEPAD_BUTTON_LEFT_FACE_UP')
      end

      it('is both') { expect(window.buttons).to eq(Ruby::Gbc::Joypad::A | Ruby::Gbc::Joypad::UP) }
    end
  end

  describe '#follow' do
    subject(:window) { described_class.new(hidden: true) }

    let(:keys) { Ruby::Gbc::Frontends::Config::DEFAULT_KEYS.merge(a: %w[space]) }

    before { window }

    after { window.close }

    context 'when the config has no mappings of gamepads' do
      let(:config) { Ruby::Gbc::Frontends::Config.new(keys:) }

      it 'changes the keys', :aggregate_failures do
        window.follow(config)
        SimulatedKeyboard.hold('KEY_X')
        expect(window.buttons).to eq(0)

        SimulatedKeyboard.hold('KEY_SPACE')
        expect(window.buttons).to eq(Ruby::Gbc::Joypad::A)
      end
    end

    context 'when the config has mappings of gamepads' do
      let(:config) { Ruby::Gbc::Frontends::Config.new(gamepad_mappings: '0300,Some Gamepad,a:b2,') }

      it 'gives them to raylib' do
        allow(Raylib).to receive(:SetGamepadMappings)
        window.follow(config)

        expect(Raylib).to have_received(:SetGamepadMappings).with('0300,Some Gamepad,a:b2,')
      end
    end
  end

  describe '#play' do
    subject(:window) { described_class.new(sound:, hidden: true) }

    after { window.close }

    context 'when there is no sound card' do
      let(:sound) { nil }

      it('does nothing') { expect { window.play([1] * 1608) }.not_to raise_error }
    end

    context 'when there is a sound card' do
      let(:sound) { instance_double(described_class::SoundStream, room?: true, submit: nil) }

      it 'gives the samples to it' do
        window.play([1] * 1608)

        expect(sound).to have_received(:submit).with([1] * 1608)
      end
    end
  end

  describe '#present' do
    subject(:window) { described_class.new(messages:, scale:, sound:, monitor_awake:, hidden: true) }

    let(:monitor_awake) { instance_double(Ruby::Gbc::Frontends::MonitorAwake, playing: nil) }
    let(:screenshots) { instance_double(Ruby::Gbc::Frontends::Screenshots, save: 'red.png') }
    let(:messages) { StringIO.new }
    let(:state_slots) do
      instance_double(
        Ruby::Gbc::Saves::StateSlots,
        save: 'saved',
        load: 'loaded',
        choose_previous: 'slot 1',
        choose_next: 'slot 3'
      )
    end
    let(:pacing) { instance_double(Ruby::Gbc::Frontends::FramePacing, play: nil, wait: nil) }
    let(:frame_rate) { instance_double(Ruby::Gbc::Frontends::FrameRate, tick: nil, to_s: '60.0 fps') }

    before do
      allow(Ruby::Gbc::Frontends::Jit).to receive(:running).and_return('zjit')
      allow(Ruby::Gbc::Frontends::FramePacing).to receive(:new).and_return(pacing)
      allow(Ruby::Gbc::Frontends::FrameRate).to receive(:new).and_return(frame_rate)
      window.show_game(screenshots:, state_slots:)
      allow(Raylib).to receive(:DrawText).and_call_original
    end

    after { window.close }

    context 'when the scale is 2' do
      let(:scale) { 2 }
      let(:sound) { nil }

      # F leaves no text over the picture.
      before { SimulatedKeyboard.hold('KEY_F') }

      it 'fills the whole window, from the first frame on' do
        white = Array.new(23_040, 0x7FFF)

        expect(shown_pixels { window.present(white) }).to eq([[[255, 255, 255]] * 320] * 288)
      end
    end

    context 'when who plays is looking at the window' do
      let(:scale) { 1 }
      let(:sound) { nil }

      before { allow(Raylib).to receive(:IsWindowFocused).and_return(true) }

      it 'keeps the monitor on' do
        window.present(Array.new(23_040, 0))

        expect(monitor_awake).to have_received(:playing).with(true).once
      end

      it 'lets it turn off when the game is paused' do
        SimulatedKeyboard.hold('KEY_P')
        window.present(Array.new(23_040, 0))

        expect(monitor_awake).to have_received(:playing).with(false).once
      end
    end

    context 'when another window has the focus' do
      let(:scale) { 1 }
      let(:sound) { nil }

      before { allow(Raylib).to receive(:IsWindowFocused).and_return(false) }

      it 'lets the monitor turn off' do
        window.present(Array.new(23_040, 0))

        expect(monitor_awake).to have_received(:playing).with(false).once
      end
    end

    context 'when the window is larger than the picture' do
      let(:scale) { 1 }
      let(:sound) { nil }

      before { allow(Raylib).to receive_messages(GetRenderWidth: 1920, GetRenderHeight: 1080) }

      it 'writes at the corner of the picture' do
        window.present(Array.new(23_040, 0))

        expect(Raylib).to have_received(:DrawText).with(/fps/, 368, 8, any_args)
      end
    end

    context 'when the scale is 1' do
      let(:scale) { 1 }
      let(:sound) { nil }
      let(:frame_buffer) { Array.new(23_040, 0) }

      context 'and no key is pressed' do
        it 'counts the frame, waits for its time, and goes on', :aggregate_failures do
          window.present(frame_buffer)

          expect(frame_rate).to have_received(:tick).once
          expect(pacing).to have_received(:wait).once
          expect(window).to have_attributes(closed?: false, paused?: false)
          expect(screenshots).not_to have_received(:save)
        end

        # The green of raylib.
        it 'shows the frames per second and the JIT, in green over the picture', :aggregate_failures do
          pixels = shown_pixels { window.present(frame_buffer) }

          expect(Raylib).to have_received(:DrawText).with('60.0 fps, zjit', any_args)
          expect(pixels.flatten(1).uniq).to contain_exactly([0, 0, 0], [0, 228, 48])
        end
      end

      # As in the first frames, before the JIT starts.
      context 'and no JIT is on' do
        before { allow(Ruby::Gbc::Frontends::Jit).to receive(:running).and_return(nil) }

        it 'says so' do
          window.present(frame_buffer)

          expect(Raylib).to have_received(:DrawText).with('60.0 fps, no JIT', any_args)
        end
      end

      # https://github.com/mattcurrie/dmg-acid2
      context 'and a ROM runs', test_rom: 'dmg-acid2/dmg-acid2.gb' do
        let(:console) do
          path = test_rom_path('dmg-acid2/dmg-acid2.gb')

          Ruby::Gbc::Console.new(cartridge: Ruby::Gbc::Cartridge::Loader.from_file(path))
        end

        # F leaves no text over the picture.
        before do
          SimulatedKeyboard.hold('KEY_F')
          10.times { console.run_frame }
        end

        it 'shows the same picture, pixel by pixel, that is saved with no window' do
          shown = shown_pixels { window.present(console.frame_buffer) }
          saved = ChunkyPNG::Image.from_blob(Ruby::Gbc::Frontends::Png.encode(console.frame_buffer)).pixels

          expect(shown.flatten(1)).to eq(saved.map { |colour| ChunkyPNG::Color.to_truecolor_bytes(colour) })
        end
      end

      context 'and the key to leave is pressed' do
        before do
          names = { key_names: %w[q], gamepad_button_names: [] }
          window.follow(Ruby::Gbc::Frontends::Config.parse("keys:\n  quit: q\n", **names))
          SimulatedKeyboard.hold('KEY_Q')
        end

        it('closes') { expect { window.present(frame_buffer) }.to change(window, :closed?).to(true) }
      end

      context 'and P is pressed' do
        before { SimulatedKeyboard.hold('KEY_P') }

        it 'pauses, says only that, and stays so while the key is held', :aggregate_failures do
          2.times { window.present(frame_buffer) }

          expect(window).to be_paused
          expect(Raylib).to have_received(:DrawText).twice
          expect(Raylib).to have_received(:DrawText).with('paused', any_args).twice
        end

        it 'goes on when it is pressed again' do
          window.present(frame_buffer)
          SimulatedKeyboard.release('KEY_P')
          window.present(frame_buffer)
          SimulatedKeyboard.hold('KEY_P')

          expect { window.present(frame_buffer) }.to change(window, :paused?).to(false)
        end
      end

      context 'and F is pressed' do
        before { SimulatedKeyboard.hold('KEY_F') }

        it 'hides the frames per second, and they stay hidden while the key is held' do
          2.times { window.present(frame_buffer) }

          expect(Raylib).not_to have_received(:DrawText)
        end

        it 'shows them when it is pressed again' do
          window.present(frame_buffer)
          SimulatedKeyboard.release('KEY_F')
          window.present(frame_buffer)
          SimulatedKeyboard.hold('KEY_F')
          window.present(frame_buffer)

          expect(Raylib).to have_received(:DrawText).once
        end
      end

      context 'and F11 is pressed' do
        let(:full_screen) { FakeFullScreen.new }

        before do
          allow(Raylib).to receive(:ToggleBorderlessWindowed) { full_screen.toggle }
          allow(Raylib).to receive(:IsWindowState) { |flag| full_screen.state?(flag) }
          SimulatedKeyboard.hold('KEY_F11')
        end

        it 'fills the monitor, and still does while the key is held' do
          2.times { window.present(frame_buffer) }

          expect(window).to be_full_screen
        end

        it 'is a window again when it is pressed again' do
          window.present(frame_buffer)
          SimulatedKeyboard.release('KEY_F11')
          window.present(frame_buffer)
          SimulatedKeyboard.hold('KEY_F11')
          window.present(frame_buffer)

          expect(window).not_to be_full_screen
        end
      end

      context 'and M is pressed' do
        before { SimulatedKeyboard.hold('KEY_M') }

        it('goes on, with no sound to take away') { expect { window.present(frame_buffer) }.not_to raise_error }
      end

      context 'and a key of the states is pressed' do
        it 'saves with F5, and shows what came of it, below the other text', :aggregate_failures do
          SimulatedKeyboard.hold('KEY_F5')
          2.times { window.present(frame_buffer) }

          expect(state_slots).to have_received(:save).once
          expect(Raylib).to have_received(:DrawText).with('saved', 8, 28, any_args).twice
        end

        it 'goes back with F7' do
          SimulatedKeyboard.hold('KEY_F7')
          window.present(frame_buffer)

          expect(Raylib).to have_received(:DrawText).with('loaded', any_args)
        end

        it 'chooses the slot before with F6' do
          SimulatedKeyboard.hold('KEY_F6')
          window.present(frame_buffer)

          expect(Raylib).to have_received(:DrawText).with('slot 1', any_args)
        end

        it 'chooses the slot after with F8' do
          SimulatedKeyboard.hold('KEY_F8')
          window.present(frame_buffer)

          expect(Raylib).to have_received(:DrawText).with('slot 3', any_args)
        end
      end

      context 'and S is pressed and the picture can be saved' do
        before { SimulatedKeyboard.hold('KEY_S') }

        it 'saves the picture, and says where', :aggregate_failures do
          window.present(frame_buffer)

          expect(screenshots).to have_received(:save).with(frame_buffer)
          expect(messages.string).to eq("saved red.png\n")
        end
      end

      context 'and S is pressed but the picture cannot be saved' do
        before do
          SimulatedKeyboard.hold('KEY_S')
          allow(screenshots).to receive(:save).and_raise(Errno::ENOSPC)
        end

        it 'says so, and the game goes on', :aggregate_failures do
          expect { window.present(frame_buffer) }.not_to raise_error
          expect(messages.string).to eq("the picture was not saved: No space left on device\n")
        end
      end
    end

    # The sound card gives the pace.
    context 'when there is a sound card' do
      let(:scale) { 1 }
      let(:sound) { instance_double(described_class::SoundStream, room?: true, submit: nil, 'gain=': nil) }
      let(:frame_buffer) { Array.new(23_040, 0) }

      context 'and no key is pressed' do
        before { allow(sound).to receive_messages(room?: false, room_within?: true) }

        it 'waits for it, and not for the clock', :aggregate_failures do
          window.play([1] * 1608)
          window.present(frame_buffer)

          expect(sound).to have_received(:room_within?).once
          expect(pacing).not_to have_received(:wait)
        end
      end

      # The first picture is that of a frame that was played, with a sound of its own.
      context 'and P is pressed' do
        before { SimulatedKeyboard.hold('KEY_P') }

        it 'gives silence to it, from the second picture on', :aggregate_failures do
          window.present(frame_buffer)
          expect(sound).not_to have_received(:submit)

          window.present(frame_buffer)
          expect(sound).to have_received(:submit).with([0] * 1608).once
        end
      end

      context 'and M is pressed' do
        before { SimulatedKeyboard.hold('KEY_M') }

        it 'takes the sound away, once' do
          2.times { window.present(frame_buffer) }

          expect(sound).to have_received(:gain=).with(0.0).once
        end
      end

      context 'and the sound has no gaps' do
        it 'shows nothing about them' do
          window.present(frame_buffer)

          expect(Raylib).to have_received(:DrawText).with('60.0 fps, zjit', any_args)
        end
      end

      context 'and the sound has gaps' do
        before { 2.times { window.play([1] * 1608) } }

        it 'shows how many too' do
          window.present(frame_buffer)

          expect(Raylib).to have_received(:DrawText).with('60.0 fps, zjit, gaps in the sound: 1', any_args)
        end
      end
    end
  end

  describe '#close' do
    subject(:window) { described_class.new(monitor_awake:, hidden: true) }

    let(:monitor_awake) { instance_double(Ruby::Gbc::Frontends::MonitorAwake, playing: nil) }

    before { window }

    it('closes the window') { expect { window.close }.to change(Raylib, :IsWindowReady).from(true).to(false) }

    it 'lets the monitor turn off' do
      window.close

      expect(monitor_awake).to have_received(:playing).with(false).once
    end
  end
end

# frozen_string_literal: true

require 'fileutils'
require 'ruby/gbc/command_line'
require 'stringio'
require 'tmpdir'

RSpec.describe Ruby::Gbc::CommandLine::Browser do
  describe '#run' do
    subject(:browser) do
      described_class.new(folder: 'roms', window:, new_game:, new_preview: new_game, play_options:)
    end

    let(:window) do
      instance_double(
        Ruby::Gbc::Frontends::Window,
        show_menu: nil,
        show_game: nil,
        present: nil,
        present_menu: nil,
        play: nil,
        say: nil,
        shut: nil,
        go_on: nil,
        menu_asked?: false
      )
    end
    let(:new_game) do
      options = { model_name: nil, palette_name: nil, boot_rom_path: false, boot_rom_folder: nil }

      ->(path) { Ruby::Gbc::CommandLine::Game.new(path, **options) }
    end
    let(:play_options) { { jit:, preferences:, messages: } }
    let(:jit) { instance_double(Ruby::Gbc::Frontends::Jit, interpreted_frames: 60, start: nil, allow_compiling: nil) }
    let(:messages) { StringIO.new }
    let(:preferences) { instance_double(Ruby::Gbc::CommandLine::Preferences, save: nil) }

    around { |example| Dir.mktmpdir { |folder| Dir.chdir(folder) { example.run } } }

    before do
      Dir.mkdir('roms')
      stub_const('ENV', ENV.to_h.merge('XDG_DATA_HOME' => File.expand_path('data')))
    end

    context 'when the window was closed already' do
      before { allow(window).to receive(:shut?).and_return(true) }

      it 'shows nothing' do
        browser.run

        expect(window).not_to have_received(:show_menu)
      end
    end

    context 'when the folder has no games, and who plays wants out' do
      before { allow(window).to receive_messages(shut?: false, buttons: Ruby::Gbc::Joypad::A) }

      it 'says that there are none, until then' do
        pictures = []
        allow(window).to receive(:closed?).and_return(false, true)
        allow(window).to receive(:present_menu) { |picture, **| pictures << WrittenText.rows_of(picture) }
        browser.run

        expect(pictures).to match([include(17 => '                  ROMS')])
      end
    end

    context 'when a game is chosen, played and left' do
      before do
        File.binwrite('roms/a.gb', RomImage.build(title: 'A'))
        File.binwrite('roms/b.gb', RomImage.counting_in_its_ram)
        allow(window).to receive_messages(shut?: false, paused?: false)
        # Two frames of the list, one of the game, and one of the list again.
        allow(window).to receive(:closed?).and_return(false, false, false, true, false, true)
        # Before the list and the game the buttons are read once more. Start is held from the game on, and is no
        # choice.
        allow(window)
          .to receive(:buttons)
          .and_return(0, Ruby::Gbc::Joypad::DOWN, Ruby::Gbc::Joypad::A, 0, Ruby::Gbc::Joypad::START)
      end

      it 'has a menu that can go back to the list, and quit' do
        allow(Ruby::Gbc::Frontends::Pausable).to receive(:new).and_call_original
        browser.run
        entries = %i[resume save_state load_state settings controls restart back_to_list quit]

        expect(Ruby::Gbc::Frontends::Pausable).to have_received(:new).with(window, hash_including(entries:))
      end

      it 'plays it, writes its save, and shows the list again with the cursor on it', :aggregate_failures do
        pictures = []
        allow(window).to receive(:present_menu) { |picture, **| pictures << WrittenText.rows_of(picture) }
        browser.run

        expect(window).to have_received(:show_game).once
        expect(File.binread('data/ruby-gbc/saves/b.sav').getbyte(0)).to eq(1)
        expect(pictures.first).to include(23 => '   A', 24 => '  ▶B')
        expect(pictures.last).to include(24 => '  ▶B                                ♥')
      end
    end

    context 'when who plays asks for the menu over the list' do
      before do
        File.binwrite('roms/a.gb', RomImage.build(title: 'A'))
        allow(window).to receive(:shut?).and_return(false)
      end

      context 'and chooses to quit' do
        before do
          allow(window).to receive_messages(closed?: false)
          allow(window).to receive(:menu_asked?).and_return(true, false)
          allow(window).to receive(:buttons).and_return(0, 0, *[Ruby::Gbc::Joypad::DOWN, 0] * 3, Ruby::Gbc::Joypad::A)
        end

        it 'shows the menu, and shuts the window', :aggregate_failures do
          pictures = []
          allow(window).to receive(:present_menu) { |picture, **| pictures << WrittenText.rows_of(picture) }
          browser.run

          expect(pictures.values_at(0, 1, -1)).to match(
            [
              include(23 => '  ▶A'),
              include(18 => '             ▶SETTINGS'),
              include(20 => '             ▶QUIT')
            ]
          )
          expect(window).to have_received(:shut).once
        end
      end

      context 'and closes it again' do
        before do
          allow(window).to receive(:menu_asked?).and_return(true, true, false)
          allow(window).to receive(:buttons).and_return(0)
          allow(window).to receive(:closed?).and_return(false, false, false, true)
        end

        it 'shows the list again, and does not shut the window', :aggregate_failures do
          pictures = []
          allow(window).to receive(:present_menu) { |picture, **| pictures << WrittenText.rows_of(picture) }
          browser.run

          expect(pictures).to match(
            [
              include(23 => '  ▶A'),
              include(17 => '             ▶RESUME'),
              include(23 => '  ▶A')
            ]
          )
          expect(window).not_to have_received(:shut)
        end

        # The console or the palette of the next games may be another one by now.
        it 'starts the preview again, and keeps what was changed in the menu', :aggregate_failures do
          preview = instance_double(Ruby::Gbc::Frontends::Browser::Preview, tick: nil, frame_buffer: nil, problem: nil)
          allow(preview).to receive(:focus)
          allow(Ruby::Gbc::Frontends::Browser::Preview).to receive(:new).and_return(preview)
          browser.run

          expect(preview).to have_received(:focus).twice
          expect(preferences).to have_received(:save).once
        end

        it 'says why, when that cannot be kept' do
          allow(preferences).to receive(:save).and_return('the settings were not saved')
          browser.run

          expect(window).to have_received(:say).with('the settings were not saved').once
        end
      end
    end

    context 'when the game that is chosen cannot be played' do
      before do
        File.write('roms/broken.gb', '')
        allow(window).to receive(:shut?).and_return(false)
        allow(window).to receive(:buttons).and_return(0, Ruby::Gbc::Joypad::A)
        allow(window).to receive(:closed?).and_return(false, true)
      end

      it 'says why, in the window and in the terminal, and goes back to the list', :aggregate_failures do
        browser.run

        expect(window).to have_received(:say).with('not a Game Boy ROM: it has 0 bytes, and the header needs 336')
        expect(messages.string).to eq("BROKEN: not a Game Boy ROM: it has 0 bytes, and the header needs 336\n")
        expect(window).to have_received(:show_menu).twice
      end
    end

    context 'when the save of the game cannot be written, and that is known before it starts' do
      before do
        File.binwrite('roms/b.gb', RomImage.counting_in_its_ram)
        FileUtils.mkdir_p('data/ruby-gbc/saves/b.sav')
        allow(window).to receive(:shut?).and_return(false)
        allow(window).to receive(:buttons).and_return(0, Ruby::Gbc::Joypad::A)
        allow(window).to receive(:closed?).and_return(false, true)
      end

      it 'says what the system says and of which file, before anything is lost', :aggregate_failures do
        browser.run

        expect(window).to have_received(:say).with(%r{ruby-gbc/saves/b\.sav: Is a directory\z})
        expect(window).not_to have_received(:show_game)
      end
    end

    context 'when the save of the game cannot be written at its end' do
      before do
        File.binwrite('roms/b.gb', RomImage.counting_in_its_ram)
        allow(window).to receive(:buttons).and_return(0, Ruby::Gbc::Joypad::A)
        allow(window).to receive(:paused?).and_return(false)
        allow(window).to receive(:closed?).and_return(false, false, true)
        # In the only frame of the game, something takes the place of its save.
        allow(window).to receive(:present) { FileUtils.mkdir_p('data/ruby-gbc/saves/b.sav/x') }
      end

      context 'but the window is open' do
        before { allow(window).to receive(:shut?).and_return(false) }

        it 'says of which file, and goes back to the list', :aggregate_failures do
          browser.run

          expect(window).to have_received(:say).with(/b\.sav.*: \w/)
          expect(messages.string).to include('b.sav')
          expect(window).to have_received(:show_menu).twice
        end
      end

      context 'and the window was closed' do
        before { allow(window).to receive(:shut?).and_return(false, true) }

        it('fails, because nobody else can say it') { expect { browser.run }.to raise_error(SystemCallError) }
      end
    end
  end
end

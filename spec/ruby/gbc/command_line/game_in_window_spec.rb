# frozen_string_literal: true

require 'fileutils'
require 'ruby/gbc/command_line'
require 'stringio'
require 'tmpdir'

RSpec.describe Ruby::Gbc::CommandLine::GameInWindow do
  describe '#play_in' do
    subject(:game_in_window) { described_class.new(game, jit:, preferences:, messages:) }

    let(:game) do
      Ruby::Gbc::CommandLine::Game
        .new('game.gb', model_name: nil, palette_name: nil, boot_rom_path: false, boot_rom_folder: nil)
    end
    let(:messages) { StringIO.new }
    let(:preferences) { instance_double(Ruby::Gbc::CommandLine::Preferences, save: nil) }
    let(:jit) { instance_double(Ruby::Gbc::Frontends::Jit, interpreted_frames: 60, start: nil, allow_compiling: nil) }
    let(:window) do
      instance_double(
        Ruby::Gbc::Frontends::Window,
        show_game: nil,
        present: nil,
        present_menu: nil,
        play: nil,
        go_on: nil,
        say: nil
      )
    end

    around { |example| Dir.mktmpdir { |folder| Dir.chdir(folder) { example.run } } }

    before do
      File.binwrite('game.gb', RomImage.counting_in_its_ram)
      stub_const('ENV', ENV.to_h.merge('XDG_DATA_HOME' => Dir.pwd))
      allow(window).to receive_messages(paused?: false, buttons: 0)
    end

    # The game adds 1 to its save each time that it starts.
    context 'when who plays closes the window' do
      before do
        allow(window).to receive(:menu_asked?).and_return(false)
        allow(window).to receive(:closed?).and_return(false, true)
      end

      it 'plays once, and writes the save', :aggregate_failures do
        game_in_window.play_in(window, ways_out: [])

        expect(window).to have_received(:show_game).once
        expect(File.binread('ruby-gbc/saves/game.sav').getbyte(0)).to eq(1)
      end
    end

    context 'when who plays chooses to start again' do
      let(:down) { Ruby::Gbc::Joypad::DOWN }
      let(:to_start_again) { [*[down, 0] * 5, Ruby::Gbc::Joypad::A] }

      before do
        allow(window).to receive(:menu_asked?).and_return(true, false)
        allow(window).to receive(:closed?).and_return(*[false] * 14, true)
        # One is read when the game starts, one in its only frame, and one when the menu opens.
        allow(window).to receive(:buttons).and_return(0, 0, 0, *to_start_again, 0)
      end

      it 'turns the console off and on, with the save that it left', :aggregate_failures do
        game_in_window.play_in(window, ways_out: [])

        expect(window).to have_received(:show_game).twice
        expect(File.binread('ruby-gbc/saves/game.sav').getbyte(0)).to eq(2)
      end

      it 'keeps the slot that was chosen, though nothing was saved in it' do
        slots = []
        allow(window).to receive(:show_game) do |state_slots:, **|
          slots << state_slots.current
          state_slots.choose(3)
        end
        game_in_window.play_in(window, ways_out: [])

        expect(slots).to eq([0, 3])
      end
    end

    context 'when who plays chooses to start again or to go back, but the save cannot be written' do
      let(:down) { Ruby::Gbc::Joypad::DOWN }
      let(:to_the_last_entry) { [*[down, 0] * 6, Ruby::Gbc::Joypad::A] }

      before do
        allow(window).to receive(:menu_asked?).and_return(true, false)
        allow(window).to receive(:closed?).and_return(*[false] * 16, true)
        allow(window).to receive(:buttons).and_return(0, 0, 0, *to_the_last_entry, 0)
        # While the menu is open, something takes the place of the save, and it goes away in the next frame.
        allow(window).to receive(:present_menu) { FileUtils.mkdir_p('ruby-gbc/saves/game.sav/x') }
        allow(window).to receive(:say) { FileUtils.rm_rf('ruby-gbc/saves/game.sav') }
      end

      it 'says why, and goes on with the same game, so that nothing is lost', :aggregate_failures do
        game_in_window.play_in(window, ways_out: %i[back_to_list])

        expect(window).to have_received(:say).with(/game\.sav.*: \w/).once
        expect(messages.string).to include('game.sav')
        expect(window).to have_received(:show_game).twice
        expect(File.binread('ruby-gbc/saves/game.sav').getbyte(0)).to eq(1)
      end
    end
  end
end

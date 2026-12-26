# frozen_string_literal: true

require 'ruby/gbc/command_line'
require 'stringio'
require 'tmpdir'

RSpec.describe Ruby::Gbc::CommandLine::GameInWindow do
  describe '#play_in' do
    subject(:game_in_window) { described_class.new(game, jit:, colour_correction: false, messages: StringIO.new) }

    let(:game) do
      Ruby::Gbc::CommandLine::Game
        .new('game.gb', model_name: nil, palette_name: nil, boot_rom_path: false, boot_rom_folder: nil)
    end
    let(:jit) { instance_double(Ruby::Gbc::Frontends::Jit, start: nil) }
    let(:window) do
      instance_double(Ruby::Gbc::Frontends::Window, show_game: nil, present: nil, present_menu: nil, play: nil)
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
      let(:to_start_again) { [down, 0, down, 0, down, 0, Ruby::Gbc::Joypad::A] }

      before do
        allow(window).to receive(:menu_asked?).and_return(true, false)
        allow(window).to receive(:closed?).and_return(*[false] * 10, true)
        # One is read when the game starts, one in its only frame, and one when the menu opens.
        allow(window).to receive(:buttons).and_return(0, 0, 0, *to_start_again, 0)
      end

      it 'turns the console off and on, with the save that it left', :aggregate_failures do
        game_in_window.play_in(window, ways_out: [])

        expect(window).to have_received(:show_game).twice
        expect(File.binread('ruby-gbc/saves/game.sav').getbyte(0)).to eq(2)
      end
    end
  end
end

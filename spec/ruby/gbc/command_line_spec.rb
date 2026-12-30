# frozen_string_literal: true

require 'chunky_png'
require 'open3'
require 'ruby/gbc/command_line'
require 'ruby/gbc/frontends/window'
require 'stringio'
require 'tmpdir'

RSpec.describe Ruby::Gbc::CommandLine do
  describe '#call' do
    subject(:command_line) { described_class.new(arguments, output:, errors:) }

    let(:output) { StringIO.new }
    let(:errors) { StringIO.new }
    let(:usage) { described_class::USAGE }
    # Of a window in which nobody touches anything.
    let(:window_answers) do
      {
        buttons: 0,
        paused?: false,
        'fit=': nil,
        'full_screen=': nil,
        full_screen?: false,
        menu_asked?: false,
        play: nil,
        close: nil,
        show_game: nil,
        follow: nil,
        'colour_correction=': nil,
        'volume=': nil,
        volume: Ruby::Gbc::Frontends::Volume.new
      }
    end

    around { |example| Dir.mktmpdir { |folder| Dir.chdir(folder) { example.run } } }

    context 'when there are no arguments' do
      let(:arguments) { [] }

      before { stub_const('ENV', ENV.to_h.merge('XDG_CONFIG_HOME' => Dir.pwd)) }

      it 'fails with no folder to choose from, and says how to use it', :aggregate_failures do
        expect(command_line.call).to eq(1)
        expect(errors.string)
          .to eq("ruby-gbc: which ROM? There is no folder called roms here to choose one from\n#{usage}")
      end
    end

    context 'when it is asked for help' do
      let(:arguments) { ['-h'] }

      it 'explains itself, and does not fail', :aggregate_failures do
        expect(command_line.call).to eq(0)
        expect(output.string).to include('Usage: ruby-gbc [ROM | FOLDER] [options]', 'ruby-gbc run', '--scale NUMBER')
        expect(output.string).to include('--[no-]colour-correction', '--[no-]boot-rom', '--model', '--jit')
        expect(output.string).to include('--config FILE', 'Keys, if')
      end
    end

    context 'when it is asked for its version' do
      let(:arguments) { ['-v'] }

      it('prints it') { expect { command_line.call }.to change(output, :string).to("ruby-gbc #{Ruby::Gbc::VERSION}\n") }
    end

    context 'when `run` is asked for help' do
      let(:arguments) { ['run', '-h'] }

      it 'explains the options, and does not fail', :aggregate_failures do
        expect(command_line.call).to eq(0)
        expect(output.string).to include('--frames NUMBER', '--input FILE', '--save FILE', '--screenshot FILE')
        expect(output.string).to include('--wav FILE')
        expect(output.string).to include('--model MODEL', '--[no-]boot-rom FILE', '--jit JIT')
      end

      it 'has an example of the buttons, in lines of their own' do
        command_line.call

        expect(output.string).to match(/^ +- \{ frame: 120, held: \[start, a\] \}$/)
      end
    end

    context 'when `run` is asked for the version' do
      let(:arguments) { ['run', '--version'] }

      it('prints it') { expect { command_line.call }.to change(output, :string).to("ruby-gbc #{Ruby::Gbc::VERSION}\n") }
    end

    context 'when an argument is empty' do
      let(:arguments) { ['run', ''] }

      it 'fails, and says so', :aggregate_failures do
        expect(command_line.call).to eq(1)
        expect(errors.string).to eq("ruby-gbc: one of the arguments is empty\n#{usage}")
      end
    end

    context 'when an argument is not text' do
      let(:arguments) { ['run', "caf\xE9.gb"] }

      it 'fails, and shows it', :aggregate_failures do
        expect(command_line.call).to eq(1)
        expect(errors.string).to eq("ruby-gbc: \"caf\\xE9.gb\" is not text in UTF-8\n#{usage}")
      end
    end

    context 'when `run` has no ROM' do
      let(:arguments) { ['run'] }

      it('says so') do
        expect { command_line.call }.to change(errors, :string).to("ruby-gbc: which ROM?\n#{usage}")
      end
    end

    context 'when `run` has two ROMs' do
      let(:arguments) { ['run', 'one.gb', 'two.gb'] }

      it 'names the one that it did not expect' do
        expect { command_line.call }
          .to change(errors, :string).to("ruby-gbc: only one ROM at a time, and not \"two.gb\" too\n#{usage}")
      end
    end

    context 'when an option does not exist' do
      let(:arguments) { ['run', 'game.gb', '--turbo'] }

      it 'fails, and names it', :aggregate_failures do
        expect(command_line.call).to eq(1)
        expect(errors.string).to eq("ruby-gbc: invalid option: --turbo\n#{usage}")
      end
    end

    context 'when the number of frames is 0' do
      let(:arguments) { ['run', 'game.gb', '--frames', '0'] }

      it('says so') do
        expect { command_line.call }.to change(errors, :string).to("ruby-gbc: it cannot play 0 frames\n#{usage}")
      end
    end

    context 'when the number of frames is negative' do
      let(:arguments) { ['run', 'game.gb', '--frames', '-5'] }

      it('says so') do
        expect { command_line.call }.to change(errors, :string).to("ruby-gbc: it cannot play -5 frames\n#{usage}")
      end
    end

    context 'when the ROM does not exist' do
      let(:arguments) { ['run', 'Boy - The Game.gb'] }

      it 'fails with a sentence', :aggregate_failures do
        expect(command_line.call).to eq(1)
        expect(errors.string).to eq("ruby-gbc: Boy - The Game.gb: No such file or directory\n")
      end
    end

    context 'when the file is not a ROM' do
      let(:arguments) { ['run', 'letter.txt'] }

      before { File.write('letter.txt', 'Dear Mario,') }

      it 'fails with a sentence', :aggregate_failures do
        expect(command_line.call).to eq(1)
        expect(errors.string)
          .to eq("ruby-gbc: not a Game Boy ROM: it has 11 bytes, and the header needs 336\n")
      end
    end

    context 'when the script of buttons is wrong' do
      let(:arguments) { ['run', 'game.gb', '--input', 'buttons.yml'] }

      before { File.write('buttons.yml', '- { frame: 1, held: a }') }

      it 'says what is wrong' do
        expect { command_line.call }
          .to change(errors, :string).to("ruby-gbc: the entry 1 of the input script needs `held`, a list of buttons\n")
      end
    end

    context 'when the model does not exist' do
      let(:arguments) { ['run', 'game.gb', '--model', 'gba'] }

      it 'fails, and names it' do
        expect { command_line.call }.to change(errors, :string).to("ruby-gbc: invalid argument: --model gba\n#{usage}")
      end
    end

    context 'when the JIT does not exist' do
      let(:arguments) { ['run', 'game.gb', '--jit', 'warp'] }

      it 'fails, and names it' do
        expect { command_line.call }.to change(errors, :string).to("ruby-gbc: invalid argument: --jit warp\n#{usage}")
      end
    end

    context 'when the picture cannot be saved' do
      let(:arguments) { ['run', 'game.gb', '--screenshot', '.'] }

      before do
        File.binwrite('game.gb', RomImage.build)
        allow(Ruby::Gbc::Frontends::Driver).to receive(:new).and_call_original
      end

      it 'fails before it plays', :aggregate_failures do
        expect(command_line.call).to eq(1)
        expect(errors.string).to eq("ruby-gbc: .: Is a directory\n")
        expect(Ruby::Gbc::Frontends::Driver).not_to have_received(:new)
      end
    end

    context 'when the sound cannot be saved' do
      let(:arguments) { ['run', 'game.gb', '--wav', '.'] }

      before do
        File.binwrite('game.gb', RomImage.build)
        allow(Ruby::Gbc::Frontends::Driver).to receive(:new).and_call_original
      end

      it 'fails before it plays', :aggregate_failures do
        expect(command_line.call).to eq(1)
        expect(errors.string).to eq("ruby-gbc: .: Is a directory\n")
        expect(Ruby::Gbc::Frontends::Driver).not_to have_received(:new)
      end
    end

    # YJIT starts after 60 frames.
    context 'when it plays 61 frames' do
      before do
        File.binwrite('game.gb', RomImage.build)
        allow(RubyVM::YJIT).to receive_messages(enable: true, enabled?: false)
        allow(RubyVM::ZJIT).to receive_messages(enable: true, enabled?: false)
      end

      context 'and nobody chose a JIT' do
        let(:arguments) { %w[run game.gb --frames 61] }

        it 'starts ZJIT', :aggregate_failures do
          command_line.call

          expect(RubyVM::ZJIT).to have_received(:enable)
          expect(RubyVM::YJIT).not_to have_received(:enable)
        end
      end

      context 'and the JIT is YJIT' do
        let(:arguments) { %w[run game.gb --frames 61 --jit yjit] }

        it 'starts it', :aggregate_failures do
          command_line.call

          expect(RubyVM::YJIT).to have_received(:enable)
          expect(RubyVM::ZJIT).not_to have_received(:enable)
        end
      end

      context 'and it is to have no JIT' do
        let(:arguments) { %w[run game.gb --frames 61 --jit none] }

        it 'starts none', :aggregate_failures do
          command_line.call

          expect(RubyVM::ZJIT).not_to have_received(:enable)
          expect(RubyVM::YJIT).not_to have_received(:enable)
        end
      end
    end

    # The window has specs of its own (spec/ruby/gbc/frontends/window_spec.rb).
    context 'when it is asked to play in a window' do
      let(:window) { instance_double(Ruby::Gbc::Frontends::Window, **window_answers) }
      let(:sound) { instance_double(Ruby::Gbc::Frontends::Window::SoundStream, close: nil) }
      let(:monitor_awake) { Ruby::Gbc::Frontends::MonitorAwake.new }

      before do
        stub_const('ENV', ENV.to_h.merge('XDG_DATA_HOME' => File.expand_path('data'), 'XDG_CONFIG_HOME' => Dir.pwd))
        allow(Ruby::Gbc::Frontends::Window::SoundStream).to receive(:open).and_return(sound)
        allow(Ruby::Gbc::Frontends::MonitorAwake).to receive(:for).and_return(monitor_awake)
        allow(window).to receive(:closed?).and_return(false, true)
        allow(window).to receive(:present)
        allow(Ruby::Gbc::Frontends::Window).to receive(:new).and_return(window)
      end

      context 'but the scale is 0' do
        let(:arguments) { %w[game.gb --scale 0] }

        it('says so') do
          expect { command_line.call }.to change(errors, :string).to("ruby-gbc: the scale cannot be 0\n#{usage}")
        end
      end

      context 'but the scale is negative' do
        let(:arguments) { %w[game.gb --scale -2] }

        it('says so') do
          expect { command_line.call }.to change(errors, :string).to("ruby-gbc: the scale cannot be -2\n#{usage}")
        end
      end

      context 'but `run` comes after an option' do
        let(:arguments) { %w[--jit yjit run game.gb] }

        it('says that it comes first') do
          expect { command_line.call }
            .to change(errors, :string).to("ruby-gbc: `run` comes before the options\n#{usage}")
        end
      end

      context 'but the ROM does not exist' do
        let(:arguments) { %w[game.gb] }

        it 'fails before it opens a window', :aggregate_failures do
          expect(command_line.call).to eq(1)
          expect(errors.string).to eq("ruby-gbc: game.gb: No such file or directory\n")
          expect(Ruby::Gbc::Frontends::Window).not_to have_received(:new)
        end
      end

      context 'but there is no window to open' do
        let(:arguments) { %w[game.gb] }

        before do
          File.binwrite('game.gb', RomImage.build)
          allow(Ruby::Gbc::Frontends::Window)
            .to receive(:new).and_raise(Ruby::Gbc::Frontends::Window::NotAvailable, 'no display')
        end

        it 'fails with a sentence', :aggregate_failures do
          expect(command_line.call).to eq(1)
          expect(errors.string).to eq("ruby-gbc: no display\n")
        end
      end

      context 'but the JIT is not in this Ruby' do
        let(:arguments) { %w[game.gb --jit zjit] }

        before do
          File.binwrite('game.gb', RomImage.build)
          allow(Ruby::Gbc::Frontends::Jit)
            .to receive(:new).and_raise(Ruby::Gbc::Frontends::Jit::Unavailable, 'there is no zjit')
        end

        it 'fails before it opens a window', :aggregate_failures do
          expect(command_line.call).to eq(1)
          expect(Ruby::Gbc::Frontends::Window).not_to have_received(:new)
        end
      end

      context 'but it fails while it plays' do
        let(:arguments) { %w[game.gb] }

        before do
          File.binwrite('game.gb', RomImage.build)
          allow(window).to receive(:present).and_raise(Interrupt)
        end

        it 'closes the window all the same', :aggregate_failures do
          expect(command_line.call).to eq(130)
          expect(window).to have_received(:close).once
          expect(sound).to have_received(:close).once
        end
      end

      context 'and it gets nothing but a ROM' do
        let(:arguments) { ['folder/The Game.gb'] }

        before do
          Dir.mkdir('folder')
          File.binwrite('folder/The Game.gb', RomImage.build)
          allow(Ruby::Gbc::Frontends::Screenshots).to receive(:new).and_call_original
        end

        it 'plays until the window closes, and names the pictures after the game', :aggregate_failures do
          expect(command_line.call).to eq(0)
          expect(Ruby::Gbc::Frontends::Window)
            .to have_received(:new)
            .with(messages: output, scale: 4, sound:, monitor_awake:)
          expect(Ruby::Gbc::Frontends::Screenshots).to have_received(:new).with(name: 'The Game')
          expect(window).to have_received(:present).once
          expect(window).to have_received(:close).once
        end

        it 'has a menu that can quit, and with no list to go back to' do
          allow(Ruby::Gbc::Frontends::Pausable).to receive(:new).and_call_original
          command_line.call

          expect(Ruby::Gbc::Frontends::Pausable)
            .to have_received(:new)
            .with(window, hash_including(entries: %i[resume save_state load_state settings controls restart quit]))
        end
      end

      context 'and it gets a JIT' do
        let(:arguments) { %w[game.gb --jit none] }

        before do
          File.binwrite('game.gb', RomImage.build)
          allow(Ruby::Gbc::Frontends::Jit).to receive(:new).and_call_original
        end

        it 'plays with that one' do
          command_line.call

          expect(Ruby::Gbc::Frontends::Jit).to have_received(:new).with('none')
        end
      end

      context 'and it gets a scale' do
        let(:arguments) { %w[--scale 2 game.gb] }

        before { File.binwrite('game.gb', RomImage.build) }

        it 'opens a window of that scale' do
          command_line.call

          expect(Ruby::Gbc::Frontends::Window).to have_received(:new).with(hash_including(scale: 2))
        end
      end

      context 'and it gets a palette, but the game cannot have one' do
        let(:arguments) { %w[game.gb --palette up] }

        before { File.binwrite('game.gb', RomImage.build) }

        it 'says so, and opens no window', :aggregate_failures do
          expect(command_line.call).to eq(1)
          expect(errors.string).to start_with('ruby-gbc: only a game of the original has palettes to choose')
          expect(Ruby::Gbc::Frontends::Window).not_to have_received(:new)
        end
      end

      context 'and it is asked to fill the monitor' do
        let(:arguments) { %w[game.gb --full-screen] }

        before { File.binwrite('game.gb', RomImage.build) }

        it 'does' do
          command_line.call

          expect(window).to have_received(:full_screen=).with(true)
        end
      end

      # Only the Color has the screen that the correction imitates. The original has greys.
      context 'and the console is the original' do
        let(:arguments) { %w[game.gb --colour-correction] }

        before { File.binwrite('game.gb', RomImage.build) }

        it 'leaves its greys as they are' do
          command_line.call

          expect(window).to have_received(:show_game).with(hash_including(of_the_color: false))
        end
      end

      context 'and the console is the Color' do
        before { File.binwrite('game.gb', RomImage.build) }

        context 'and it is asked not to correct the colours' do
          let(:arguments) { %w[game.gb --model cgb --no-colour-correction] }

          it 'shows them as the game has them' do
            command_line.call

            expect(window).to have_received(:colour_correction=).with(false).once
          end
        end

        context 'and nobody says how to show the colours' do
          let(:arguments) { %w[game.gb --model cgb] }

          it 'shows them as its screen does', :aggregate_failures do
            command_line.call

            expect(window).to have_received(:colour_correction=).with(true).once
            expect(window).to have_received(:show_game).with(hash_including(of_the_color: true))
          end
        end
      end
    end

    # Plan 33: a boot ROM in the folder runs by itself, but not in a run whose digests somebody compares.
    context 'when the user has a boot ROM in the folder' do
      let(:window) { instance_double(Ruby::Gbc::Frontends::Window, **window_answers, present: nil) }

      before do
        File.binwrite('game.gb', RomImage.build)
        FileUtils.mkdir_p('data/ruby-gbc/boot-roms')
        File.binwrite('data/ruby-gbc/boot-roms/dmg_boot.bin', "\x18\xFE".b * 128)
        File.binwrite('other.bin', "\x00".b * 256)
        stub_const('ENV', ENV.to_h.merge('XDG_DATA_HOME' => File.expand_path('data'), 'XDG_CONFIG_HOME' => Dir.pwd))
        allow(window).to receive(:closed?).and_return(false, true)
        allow(Ruby::Gbc::Frontends::Window).to receive(:new).and_return(window)
        allow(Ruby::Gbc::Frontends::Window::SoundStream).to receive(:open).and_return(nil)
        allow(Ruby::Gbc::Console).to receive(:new).and_call_original
      end

      context 'and it plays in a window' do
        context 'but it is asked for no boot ROM' do
          let(:arguments) { %w[game.gb --no-boot-rom] }

          it 'starts in the game', :aggregate_failures do
            expect(command_line.call).to eq(0)
            expect(Ruby::Gbc::Console).to have_received(:new).with(hash_including(boot_rom: nil))
          end
        end

        context 'but another boot ROM is named' do
          let(:arguments) { %w[game.gb --boot-rom other.bin] }

          it 'starts with that', :aggregate_failures do
            expect(command_line.call).to eq(0)
            expect(Ruby::Gbc::Console).to have_received(:new).with(hash_including(boot_rom: [0x00] * 256))
          end
        end

        context 'and nobody says anything about it' do
          let(:arguments) { %w[game.gb] }

          it 'starts with it', :aggregate_failures do
            expect(command_line.call).to eq(0)
            expect(Ruby::Gbc::Console).to have_received(:new).with(hash_including(boot_rom: [0x18, 0xFE] * 128))
          end
        end
      end

      context 'and it plays with no window' do
        let(:arguments) { %w[run game.gb --frames 1] }

        it 'starts in the game, so that every run is the same', :aggregate_failures do
          expect(command_line.call).to eq(0)
          expect(Ruby::Gbc::Console).to have_received(:new).with(hash_including(boot_rom: nil))
        end
      end
    end

    context 'when a boot ROM is named' do
      before { File.binwrite('game.gb', RomImage.build) }

      context 'but it does not exist' do
        let(:arguments) { %w[run game.gb --boot-rom boot.bin] }

        it 'fails with a sentence', :aggregate_failures do
          expect(command_line.call).to eq(1)
          expect(errors.string).to eq("ruby-gbc: boot.bin: No such file or directory\n")
        end
      end

      context 'but it is not of this console' do
        let(:arguments) { %w[run game.gb --boot-rom boot.bin] }

        before { File.binwrite('boot.bin', "\x00".b * 2304) }

        it 'fails with a sentence', :aggregate_failures do
          expect(command_line.call).to eq(1)
          expect(errors.string)
            .to eq("ruby-gbc: boot.bin is not a boot ROM of this console: it has 2304 bytes, and should have 256\n")
        end
      end
    end

    # What the program writes in the cartridge: LD A, $0A; LD ($0000), A enables the RAM, and INC ($A000) counts the
    # times that the game was played.
    context 'when it plays a game with a battery in a window' do
      let(:arguments) { %w[game.gb] }
      let(:window) { instance_double(Ruby::Gbc::Frontends::Window, **window_answers, present: nil) }
      let(:save) { File.expand_path('data/ruby-gbc/saves/game.sav') }

      before do
        File.binwrite('game.gb', RomImage.counting_in_its_ram)
        stub_const('ENV', ENV.to_h.merge('XDG_DATA_HOME' => File.expand_path('data'), 'XDG_CONFIG_HOME' => Dir.pwd))
        allow(window).to receive(:closed?).and_return(false, true)
        allow(Ruby::Gbc::Frontends::Window).to receive(:new).and_return(window)
        allow(Ruby::Gbc::Frontends::Window::SoundStream).to receive(:open).and_return(nil)
      end

      context 'but its save has the wrong size' do
        before do
          FileUtils.mkdir_p(File.dirname(save))
          File.binwrite(save, 'short')
        end

        it 'fails before it opens a window, and leaves the file as it was', :aggregate_failures do
          expect(command_line.call).to eq(1)
          expect(errors.string)
            .to eq("ruby-gbc: #{save} is not a save of this game: it has 5 bytes, and should have 8192\n")
          expect(Ruby::Gbc::Frontends::Window).not_to have_received(:new)
          expect(File.binread(save)).to eq('short')
        end
      end

      context 'but the save cannot be written' do
        before do
          Dir.mkdir('data')
          File.chmod(0o500, 'data')
        end

        it 'fails before it opens a window, with a sentence', :aggregate_failures do
          expect(command_line.call).to eq(1)
          expect(errors.string).to match(%r{\Aruby-gbc: .*data/ruby-gbc.*: Permission denied\n\z})
          expect(Ruby::Gbc::Frontends::Window).not_to have_received(:new)
        end
      end

      context 'and it is played for some seconds' do
        # After 2 seconds, somebody closes the window once the save is there, and waits no more than a frame for it.
        before do
          allow(window)
            .to receive(:closed?).and_invoke(*Array.new(120, -> { false }), -> { File.exist?(save) }, -> { true })
        end

        it 'saves while the window is still open', :aggregate_failures do
          expect(command_line.call).to eq(0)
          expect(window).to have_received(:present).exactly(120).times
        end
      end

      context 'and it is played twice' do
        before { allow(window).to receive(:closed?).and_return(false, true, false, true) }

        it 'goes on from where it was the first time' do
          2.times { described_class.new(arguments, output:, errors:).call }

          expect(File.binread(save).bytes).to eq([2, *Array.new(8191, 0)])
        end
      end

      context 'and something else ends it' do
        before { allow(window).to receive(:present).and_raise(Interrupt) }

        it 'saves all the same', :aggregate_failures do
          expect(command_line.call).to eq(130)
          expect(File.binread(save).getbyte(0)).to eq(1)
        end
      end
    end

    context 'when it plays a game in a window and somebody keeps a state of it' do
      let(:arguments) { %w[game.gb] }
      let(:window) { instance_double(Ruby::Gbc::Frontends::Window, **window_answers, present: nil) }

      before do
        File.binwrite('game.gb', RomImage.counting_in_its_ram)
        stub_const('ENV', ENV.to_h.merge('XDG_DATA_HOME' => File.expand_path('data'), 'XDG_CONFIG_HOME' => Dir.pwd))
        allow(window).to receive(:closed?).and_return(false, true, false, true)
        allow(Ruby::Gbc::Frontends::Window).to receive(:new).and_return(window)
        allow(Ruby::Gbc::Frontends::Window::SoundStream).to receive(:open).and_return(nil)
      end

      # Between the two runs somebody else wrote the save. The keys are pressed in the only frame of each run.
      it 'goes back to it in another run, and the save too', :aggregate_failures do
        slots = nil
        answers = []
        allow(window).to receive(:show_game) { |state_slots:, **| slots = state_slots }
        allow(window)
          .to receive(:present)
          .and_invoke(->(_picture) { answers << slots.save }, ->(_picture) { answers << slots.load })
        described_class.new(arguments, output:, errors:).call
        File.binwrite('data/ruby-gbc/saves/game.sav', "\x09".b * 8192)
        described_class.new(arguments, output:, errors:).call

        expect(answers).to eq(['slot 0: saved', 'slot 0: loaded'])
        expect(File).to exist('data/ruby-gbc/states/game/0.state')
        expect(File.binread('data/ruby-gbc/saves/game.sav').bytes).to eq([1, *Array.new(8191, 0)])
      end
    end

    # The list is that of `Browser`, which has its own specs. Here somebody closes the window at once.
    context 'when it gets no ROM, but there is a folder with games' do
      let(:window) { instance_double(Ruby::Gbc::Frontends::Window, **window_answers, shut?: true) }

      before do
        FileUtils.mkdir_p(%w[roms other chosen/ruby-gbc])
        stub_const('ENV', ENV.to_h.merge('XDG_DATA_HOME' => File.expand_path('data'), 'XDG_CONFIG_HOME' => Dir.pwd))
        allow(Ruby::Gbc::Frontends::Window).to receive(:new).and_return(window)
        allow(Ruby::Gbc::Frontends::Window::SoundStream).to receive(:open).and_return(nil)
        allow(Ruby::Gbc::CommandLine::Browser).to receive(:new).and_call_original
      end

      context 'and nobody says which' do
        let(:arguments) { [] }

        it 'shows the games of the folder roms, and closes the window at the end', :aggregate_failures do
          expect(command_line.call).to eq(0)
          expect(Ruby::Gbc::CommandLine::Browser).to have_received(:new).with(hash_including(folder: 'roms', window:))
          expect(window).to have_received(:close).once
        end
      end

      context 'and the config file names one' do
        let(:arguments) { %w[--config mine.yml] }

        before { File.write('mine.yml', "roms_directory: other\n") }

        it 'shows the games of that one' do
          command_line.call

          expect(Ruby::Gbc::CommandLine::Browser)
            .to have_received(:new)
            .with(hash_including(folder: File.expand_path('other')))
        end
      end

      context 'and the command line names one' do
        let(:arguments) { %w[chosen --config mine.yml] }

        before { File.write('mine.yml', "roms_directory: other\n") }

        it 'shows the games of that one' do
          command_line.call

          expect(Ruby::Gbc::CommandLine::Browser).to have_received(:new).with(hash_including(folder: 'chosen'))
        end
      end

      context 'and the folder of the config file is of somebody who does not exist' do
        let(:arguments) { %w[--config mine.yml] }

        before { File.write('mine.yml', "roms_directory: ~nobody-at-all/roms\n") }

        it 'fails with one sentence' do
          command_line.call

          expect(errors.string).to match(/\Aruby-gbc: roms_directory: .*nobody-at-all.*\n\z/)
        end
      end

      context 'and the folder of the config file is not there' do
        let(:arguments) { %w[--config mine.yml] }

        before { File.write('mine.yml', "roms_directory: gone\n") }

        it 'fails with one sentence, and opens no window', :aggregate_failures do
          expect(command_line.call).to eq(1)
          expect(errors.string).to match(/\Aruby-gbc: .*gone: No such file or directory\n\z/)
          expect(Ruby::Gbc::Frontends::Window).not_to have_received(:new)
        end
      end
    end

    context 'when it plays a game in a window and there is a config file' do
      let(:window) { instance_double(Ruby::Gbc::Frontends::Window, **window_answers, present: nil) }

      before do
        File.binwrite('game.gb', RomImage.build)
        FileUtils.mkdir_p('ruby-gbc')
        File.write('ruby-gbc/config.yml', "keys:\n  a: space\n")
        stub_const('ENV', ENV.to_h.merge('XDG_DATA_HOME' => File.expand_path('data'), 'XDG_CONFIG_HOME' => Dir.pwd))
        allow(window).to receive(:closed?).and_return(true)
        allow(Ruby::Gbc::Frontends::Window).to receive(:new).and_return(window)
        allow(Ruby::Gbc::Frontends::Window::SoundStream).to receive(:open).and_return(nil)
      end

      context 'and it has a mistake' do
        let(:arguments) { %w[game.gb --config other.yml] }

        before { File.write('other.yml', "keys:\n  a: spacebar\n") }

        it 'fails with one sentence that has the line, and opens no window', :aggregate_failures do
          expect(command_line.call).to eq(1)
          expect(errors.string).to eq(%(ruby-gbc: other.yml, line 2: "spacebar" is not the name of a key\n))
          expect(Ruby::Gbc::Frontends::Window).not_to have_received(:new)
        end
      end

      context 'and it is right' do
        let(:arguments) { %w[game.gb] }

        it 'plays with its keys', :aggregate_failures do
          expect(command_line.call).to eq(0)
          expect(window).to have_received(:follow).with(have_attributes(keys: include(a: %w[space])))
        end
      end

      context 'and it has settings' do
        let(:arguments) { %w[game.gb --config other.yml] }

        before { File.write('other.yml', "volume: 30\nscale: 2\nmodel: cgb\npalette: up\n") }

        it 'plays with them', :aggregate_failures do
          allow(Ruby::Gbc::Console).to receive(:new).and_call_original

          expect(command_line.call).to eq(0)
          expect(Ruby::Gbc::Frontends::Window).to have_received(:new).with(hash_including(scale: 2))
          expect(window).to have_received(:volume=).with(have_attributes(percent: 30))
          expect(Ruby::Gbc::Console)
            .to have_received(:new)
            .with(hash_including(model: Ruby::Gbc::Cgb::NonCgbMode, colours: Ruby::Gbc::Cgb::CompatibilityPalettes))
        end
      end

      context 'and it has a palette, but the game cannot have one' do
        let(:arguments) { %w[game.gb --config other.yml] }

        before { File.write('other.yml', "palette: up\n") }

        it('plays it as it is') { expect(command_line.call).to eq(0) }
      end

      context 'and the volume changed while it was playing' do
        let(:arguments) { %w[game.gb] }

        before { allow(window).to receive(:volume).and_return(Ruby::Gbc::Frontends::Volume.new(percent: 40)) }

        it 'keeps it for the next time, with the rest of the file' do
          command_line.call

          expect(File.read('ruby-gbc/config.yml')).to include("volume: 40\n", "- space\n")
        end

        it 'says why, when it cannot', :aggregate_failures do
          allow(window).to receive(:close) { FileUtils.rm_rf('ruby-gbc') }
          allow(window).to receive(:show_game) do
            FileUtils.rm_rf('ruby-gbc')
            File.write('ruby-gbc', '')
          end

          expect(command_line.call).to eq(0)
          expect(errors.string).to match(/\Athe settings were not saved: \w/)
        end
      end
    end

    # Its save is only the clock: ten numbers of 4 bytes, which start with the seconds and the minutes, and the time of
    # the file.
    context 'when it plays a game with a clock in a window, twice, ten minutes apart' do
      let(:arguments) { %w[game.gb] }
      let(:window) { instance_double(Ruby::Gbc::Frontends::Window, **window_answers, present: nil) }
      # It starts the clock, so its save is written each time: LD A, $0A; LD ($0000), A; LD A, $0C; LD ($4000), A;
      # XOR A; LD ($A000), A; JR to itself.
      let(:program) do
        [[0x3E, 0x0A], [0xEA, 0x00, 0x00], [0x3E, 0x0C], [0xEA, 0x00, 0x40], [0xAF], [0xEA, 0x00, 0xA0], [0x18, 0xFE]]
      end

      before do
        File.binwrite('game.gb', RomImage.with_program(program, type: 0x0F))
        stub_const('ENV', ENV.to_h.merge('XDG_DATA_HOME' => File.expand_path('data'), 'XDG_CONFIG_HOME' => Dir.pwd))
        allow(window).to receive(:closed?).and_return(false, true, false, true)
        allow(Ruby::Gbc::Frontends::Window).to receive(:new).and_return(window)
        allow(Ruby::Gbc::Frontends::Window::SoundStream).to receive(:open).and_return(nil)
        allow(Ruby::Gbc::Saves::TimeOfDay).to receive(:timestamp).and_return(1_800_000_000, 1_800_000_600)
      end

      it 'finds the clock ten minutes later' do
        2.times { described_class.new(arguments, output:, errors:).call }

        expect(File.binread('data/ruby-gbc/saves/game.sav').unpack('L<10 Q<'))
          .to eq([0, 10, 0, 0, 0, 0, 0, 0, 0, 0, 1_800_000_600])
      end
    end

    context 'when `run` plays a game with a clock' do
      let(:arguments) { %w[run game.gb --frames 60 --save mine.sav] }

      before do
        File.binwrite('game.gb', RomImage.with_program([[0x18, 0xFE]], type: 0x0F))
        File.binwrite('mine.sav', [58, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1_800_000_000].pack('L<10 Q<'))
      end

      # The time that it writes is that of the programs that do not know it.
      it 'counts the second that it played, and not the time since the save', :aggregate_failures do
        expect(command_line.call).to eq(0)
        expect(File.binread('mine.sav').unpack('L<10 Q<')).to eq([59, *Array.new(9, 0), 0x7FFF_FFFF_7FFF_FFFF])
      end
    end

    context 'when `run` plays a game with a battery' do
      before do
        File.binwrite('game.gb', RomImage.counting_in_its_ram)
        stub_const('ENV', ENV.to_h.merge('XDG_DATA_HOME' => File.expand_path('data'), 'XDG_CONFIG_HOME' => Dir.pwd))
      end

      context 'and nobody names a save' do
        let(:arguments) { %w[run game.gb --frames 1] }

        it 'keeps nothing, so that every run is the same', :aggregate_failures do
          expect(command_line.call).to eq(0)
          expect(Dir.children('.')).to eq(['game.gb'])
        end
      end

      context 'and the save that is named cannot be written' do
        let(:arguments) { %w[run game.gb --frames 1 --save locked/mine.sav] }

        before do
          Dir.mkdir('locked', 0o500)
          allow(Ruby::Gbc::Frontends::Driver).to receive(:new).and_call_original
        end

        it 'fails before it plays, and names it', :aggregate_failures do
          expect(command_line.call).to eq(1)
          expect(errors.string).to eq("ruby-gbc: locked/mine.sav: Permission denied\n")
          expect(Ruby::Gbc::Frontends::Driver).not_to have_received(:new)
        end
      end

      context 'and a save is named' do
        let(:arguments) { %w[run game.gb --frames 1 --save folder/mine.sav] }

        before { 2.times { described_class.new(arguments, output:, errors:).call } }

        it 'goes on from it, and writes it at the end' do
          expect(File.binread('folder/mine.sav').getbyte(0)).to eq(2)
        end
      end
    end

    context 'when `run` names a save for a game with no battery' do
      let(:arguments) { %w[run game.gb --frames 1 --save mine.sav] }

      before { File.binwrite('game.gb', RomImage.build) }

      it 'says that there is nothing to keep', :aggregate_failures do
        expect(command_line.call).to eq(1)
        expect(errors.string).to eq("ruby-gbc: this cartridge has no battery, so there is nothing to save\n")
      end
    end

    # Such as `| head -0`.
    context 'when whoever reads the output has gone' do
      let(:arguments) { ['--help'] }

      before { allow(output).to receive(:puts).and_raise(Errno::EPIPE) }

      it 'ends with no message', :aggregate_failures do
        expect(command_line.call).to eq(0)
        expect(errors.string).to be_empty
      end
    end

    context 'when Ctrl+C ends it' do
      let(:arguments) { ['run', 'game.gb'] }

      before do
        File.binwrite('game.gb', RomImage.build)
        allow(Ruby::Gbc::Console).to receive(:new).and_raise(Interrupt)
      end

      it 'ends with the code of that, and no message', :aggregate_failures do
        expect(command_line.call).to eq(130)
        expect(errors.string).to be_empty
      end
    end

    context 'when the game does not know the Color, and the Color is chosen' do
      let(:arguments) { %w[run game.gb --frames 1 --model cgb] }

      before do
        File.binwrite('game.gb', RomImage.build)
        allow(Ruby::Gbc::Console).to receive(:new).and_call_original
      end

      it 'plays it on that, as the Color plays the games of the original' do
        command_line.call

        expect(Ruby::Gbc::Console)
          .to have_received(:new)
          .with(cartridge: anything, model: Ruby::Gbc::Cgb::NonCgbMode, colours: nil, boot_rom: nil)
      end
    end

    # The buttons that Pan Docs calls a way to override the palette:
    # https://gbdev.io/pandocs/Power_Up_Sequence.html#compatibility-palettes
    context 'when somebody chooses a palette' do
      let(:arguments) { ['run', 'game.gb', '--frames', '1', '--palette', palette, '--model', model] }

      before do
        File.binwrite('game.gb', RomImage.build)
        allow(Ruby::Gbc::Console).to receive(:new).and_call_original
      end

      context 'but it does not exist' do
        let(:palette) { 'start' }
        let(:model) { 'cgb' }

        it 'fails, and names it' do
          expect { command_line.call }
            .to change(errors, :string).to("ruby-gbc: invalid argument: --palette start\n#{usage}")
        end
      end

      context 'but the console is the original' do
        let(:palette) { 'left' }
        let(:model) { 'dmg' }

        it 'fails, and says what to do' do
          expect { command_line.call }.to change(errors, :string)
            .to("ruby-gbc: only a game of the original has palettes to choose, and only with --model cgb\n")
        end
      end

      context 'but the game has colours of its own' do
        let(:palette) { 'left' }
        let(:model) { 'cgb' }

        before { File.binwrite('game.gb', RomImage.build(cgb_flag: 0x80)) }

        it 'fails, and says which games have palettes to choose' do
          expect { command_line.call }.to change(errors, :string)
            .to("ruby-gbc: only a game of the original has palettes to choose, and only with --model cgb\n")
        end
      end

      context 'and the console is the Color' do
        let(:palette) { 'left' }
        let(:model) { 'cgb' }

        it 'gives it to the console' do
          command_line.call

          expect(Ruby::Gbc::Console)
            .to have_received(:new).with(hash_including(colours: Ruby::Gbc::Cgb::CompatibilityPalettes.named('left')))
        end
      end
    end

    # Plan 25: the header chooses, and `--model` insists.
    context 'when the game knows the Color' do
      before do
        File.binwrite('game.gbc', RomImage.build(cgb_flag: 0x80))
        allow(Ruby::Gbc::Console).to receive(:new).and_call_original
      end

      context 'and nobody chooses a model' do
        let(:arguments) { %w[run game.gbc --frames 1] }

        it 'plays it on the Color' do
          command_line.call

          expect(Ruby::Gbc::Console)
            .to have_received(:new).with(cartridge: anything, model: Ruby::Gbc::Cgb, colours: nil, boot_rom: nil)
        end
      end

      context 'and the original is chosen' do
        let(:arguments) { %w[run game.gbc --frames 1 --model dmg] }

        it 'plays it on that' do
          command_line.call

          expect(Ruby::Gbc::Console)
            .to have_received(:new).with(cartridge: anything, model: Ruby::Gbc::Dmg, colours: nil, boot_rom: nil)
        end
      end
    end

    context 'when it gets nothing but a ROM' do
      let(:arguments) { ['run', 'game.gb'] }

      before { File.binwrite('game.gb', RomImage.build) }

      it 'plays a second, and saves nothing', :aggregate_failures do
        expect(command_line.call).to eq(0)
        expect(output.string).to match(/\Aframes: 60\npictures: \h{64}\nsound: \h{64}\n\z/)
        expect(Dir.children('.')).to eq(['game.gb'])
      end
    end

    # LDH A, ($00); LDH ($47), A; JR -6: the buttons are the palette of the picture. With B held it is $CD, whose first
    # shade, the one of the empty screen, is 1; with nothing held it is $CF, and the shade is 3.
    context 'when the ROM runs' do
      let(:image) { RomImage.with_program([[0xF0, 0x00], [0xE0, 0x47], [0x18, 0xFA]], length: 3) }
      let(:arguments) { %w[run game.gb --frames 010 --input buttons.yml --screenshot pictures/last.png] }

      before do
        File.binwrite('game.gb', image)
        File.write('buttons.yml', '- { frame: 2, held: [b] }')
      end

      it 'plays the frames with the buttons, and prints the digests of both outputs', :aggregate_failures do
        pictures = Ruby::Gbc::Frontends::RunDigest.new
        sound = Ruby::Gbc::Frontends::RunDigest.new
        console = Ruby::Gbc::Console.new(cartridge: Ruby::Gbc::Cartridge::Loader.from_bytes(image))
        [0, 0, *([Ruby::Gbc::Joypad::B] * 8)].each do |buttons|
          console.buttons = buttons
          console.run_frame
          pictures.add(console.frame_buffer)
          sound.add(console.samples)
        end

        expect(command_line.call).to eq(0)
        expect(output.string).to eq("frames: 10\npictures: #{pictures}\nsound: #{sound}\n")
      end

      it 'saves the last picture, in a folder that it creates' do
        command_line.call

        expect(ChunkyPNG::Image.from_file('pictures/last.png').pixels.last).to eq(0xADADADFF)
      end
    end

    # The header of the file has 44 bytes, and a sample 4.
    context 'when it saves the sound' do
      let(:arguments) { %w[run game.gb --frames 3 --wav sounds/game.wav] }

      before { File.binwrite('game.gb', RomImage.build) }

      it 'saves what the digest is of, in a folder that it creates', :aggregate_failures do
        command_line.call
        samples = File.binread('sounds/game.wav', nil, 44)

        expect(samples.bytesize / 4).to be > 2 * 803
        expect(output.string).to end_with("sound: #{Digest::SHA256.hexdigest(samples)}\n")
      end
    end

    # The whole program, with each JIT and with none: https://github.com/mattcurrie/dmg-acid2. RUBYOPT could turn the JIT
    # on from the start.
    context 'when it is run from a shell', :slow, test_rom: 'dmg-acid2/dmg-acid2.gb' do
      subject(:lines) do
        rom = test_rom_path('dmg-acid2/dmg-acid2.gb')

        %w[none yjit zjit].map do |jit|
          Open3.capture2e({ 'RUBYOPT' => nil }, program, 'run', rom, '--frames', '90', '--jit', jit)
        end
      end

      let(:program) { File.expand_path('../../../exe/ruby-gbc', __dir__) }

      it 'prints the same digests with each JIT and with none', :aggregate_failures do
        expect(lines.map(&:first).uniq).to contain_exactly(/\Aframes: 90\npictures: \h{64}\nsound: \h{64}\n\z/)
        expect(lines.map { |_line, status| status.exitstatus }).to eq([0, 0, 0])
      end
    end

    # /dev/full is a file that is always full.
    context 'when the output cannot be written' do
      let(:program) { File.expand_path('../../../exe/ruby-gbc', __dir__) }

      it 'fails' do
        _output, status = Open3.capture2e("#{program} --help > /dev/full")

        expect(status.exitstatus).to eq(1)
      end
    end

    context 'when the program fails in a shell' do
      let(:program) { File.expand_path('../../../exe/ruby-gbc', __dir__) }

      it 'gives the exit code to the shell' do
        _output, status = Open3.capture2e(program, 'run', 'nothing.gb')

        expect(status.exitstatus).to eq(1)
      end
    end
  end
end

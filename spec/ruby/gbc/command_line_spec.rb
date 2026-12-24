# frozen_string_literal: true

require 'chunky_png'
require 'open3'
require 'ruby/gbc/command_line'
require 'stringio'
require 'tmpdir'

RSpec.describe Ruby::Gbc::CommandLine do
  describe '#call' do
    subject(:command_line) { described_class.new(arguments, output:, errors:) }

    let(:output) { StringIO.new }
    let(:errors) { StringIO.new }
    let(:usage) { described_class::USAGE }

    around { |example| Dir.mktmpdir { |folder| Dir.chdir(folder) { example.run } } }

    context 'when there are no arguments' do
      let(:arguments) { [] }

      it 'fails, and says how to use it', :aggregate_failures do
        expect(command_line.call).to eq(1)
        expect(errors.string).to eq("ruby-gbc: what should it do?\n#{usage}")
      end
    end

    context 'when the command does not exist' do
      let(:arguments) { ['play'] }

      it 'fails, and says so', :aggregate_failures do
        expect(command_line.call).to eq(1)
        expect(errors.string).to eq("ruby-gbc: there is no command \"play\"\n#{usage}")
      end
    end

    context 'when it is asked for help' do
      let(:arguments) { ['--help'] }

      it 'explains itself, and does not fail', :aggregate_failures do
        expect(command_line.call).to eq(0)
        expect(output.string).to eq(usage)
      end
    end

    context 'when `run` is asked for help' do
      let(:arguments) { ['run', '--help'] }

      it 'explains the options, and does not fail', :aggregate_failures do
        expect(command_line.call).to eq(0)
        expect(output.string).to include('--frames', '--input', '--model', '--jit', '--screenshot')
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
          .to change(errors, :string).to("ruby-gbc: only one ROM at a time, and not two.gb too\n#{usage}")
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

    context 'when the ROM does not exist' do
      let(:arguments) { ['run', 'game.gb'] }

      it 'fails with a sentence', :aggregate_failures do
        expect(command_line.call).to eq(1)
        expect(errors.string).to eq("ruby-gbc: game.gb: No such file or directory\n")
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

    context 'when the model is the Game Boy Color' do
      let(:arguments) { ['run', 'game.gb', '--model', 'cgb'] }

      it 'says that there is none yet', :aggregate_failures do
        expect(command_line.call).to eq(1)
        expect(errors.string).to eq("ruby-gbc: the Game Boy Color is not emulated yet, only the dmg\n")
      end
    end

    context 'when Ctrl+C ends it' do
      let(:arguments) { ['run', 'game.gb', '--jit', 'none'] }

      before do
        File.binwrite('game.gb', RomImage.build)
        allow(Ruby::Gbc::Console).to receive(:new).and_raise(Interrupt)
      end

      it 'ends with the code of that, and no message', :aggregate_failures do
        expect(command_line.call).to eq(130)
        expect(errors.string).to be_empty
      end
    end

    context 'when it gets nothing but a ROM' do
      let(:arguments) { ['run', 'game.gb'] }

      before { File.binwrite('game.gb', RomImage.build) }

      it 'plays a second, and saves nothing', :aggregate_failures do
        expect(command_line.call).to eq(0)
        expect(output.string).to match(/\Aframes: 60, digest: \h{64}\n\z/)
        expect(Dir.children('.')).to eq(['game.gb'])
      end
    end

    # LDH A, ($00); LDH ($47), A; JR -6: the buttons are the palette of the picture. With B held it is $CD, whose first
    # shade, the one of the empty screen, is 1; with nothing held it is $CF, and the shade is 3.
    context 'when the ROM runs' do
      let(:image) { RomImage.with_program([[0xF0, 0x00], [0xE0, 0x47], [0x18, 0xFA]], length: 3) }
      let(:arguments) { %w[run game.gb --frames 4 --jit none --input buttons.yml --screenshot pictures/last.png] }

      before do
        File.binwrite('game.gb', image)
        File.write('buttons.yml', '- { frame: 2, held: [b] }')
      end

      it 'plays the frames with the buttons, and prints their digest', :aggregate_failures do
        digest = Ruby::Gbc::Frontends::FrameDigest.new
        console = Ruby::Gbc::Console.new(cartridge: Ruby::Gbc::Cartridge::Loader.from_bytes(image))
        [0, 0, Ruby::Gbc::Joypad::B, Ruby::Gbc::Joypad::B].each do |buttons|
          console.buttons = buttons
          console.run_frame
          digest.add(console.frame_buffer)
        end

        expect(command_line.call).to eq(0)
        expect(output.string).to eq("frames: 4, digest: #{digest}\n")
      end

      it 'saves the last picture, in a folder that it creates' do
        command_line.call

        expect(ChunkyPNG::Image.from_file('pictures/last.png').pixels.last).to eq(0xADADADFF)
      end
    end

    # The whole program, with a JIT and with none: https://github.com/mattcurrie/dmg-acid2. RUBYOPT could turn the JIT on
    # from the start.
    context 'when it is run from a shell', :slow, test_rom: 'dmg-acid2/dmg-acid2.gb' do
      subject(:lines) do
        rom = test_rom_path('dmg-acid2/dmg-acid2.gb')

        %w[none yjit].map do |jit|
          Open3.capture2e({ 'RUBYOPT' => nil }, program, 'run', rom, '--frames', '90', '--jit', jit)
        end
      end

      let(:program) { File.expand_path('../../../exe/ruby-gbc', __dir__) }

      it 'prints the same digest with a JIT and with none', :aggregate_failures do
        expect(lines.map(&:first).uniq).to contain_exactly(/\Aframes: 90, digest: \h{64}\n\z/)
        expect(lines.map { |_line, status| status.exitstatus }).to eq([0, 0])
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

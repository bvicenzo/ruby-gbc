# frozen_string_literal: true

require_relative '../../../bench/frame_benchmark'

FrameBenchmark.load_emulator(FrameBenchmark::Revision::REPOSITORY)

RSpec.describe FrameBenchmark::Workload do
  describe '.chosen' do
    context 'when no names are given' do
      context 'and none of the ROMs is here' do
        before { allow(File).to receive(:file?).and_return(false) }

        it 'raises an error that says how to get the free one' do
          expect { described_class.chosen(nil) }
            .to raise_error(BenchmarkTools::Error, /no ROM to play: run .*test_roms:fetch/)
        end
      end

      context 'and some of the ROMs are here' do
        before { allow(File).to receive(:file?) { |path| path.end_with?('fairylake.gb', 'pokemon-red.gb') } }

        it('has those') { expect(described_class.chosen(nil).map(&:name)).to eq(%w[fairylake pokemon-red]) }
      end
    end

    context 'when names are given' do
      context 'but there is no workload with one of them' do
        it 'raises UnknownWorkload, with the names that there are' do
          expect { described_class.chosen('fairylake,tetris') }.to raise_error(
            FrameBenchmark::UnknownWorkload,
            'there is no workload "tetris"; there are fairylake, pokemon-red, king-of-fighters-95, ' \
            'king-of-fighters-96, pokemon-crystal, cpu-instructions'
          )
        end
      end

      context 'but the ROM of one of them is not here' do
        before { allow(File).to receive(:file?).and_return(false) }

        it 'raises an error with its path' do
          expect { described_class.chosen('pokemon-red') }
            .to raise_error(BenchmarkTools::Error, %r{\Apokemon-red needs /.*/roms/pokemon-red\.gb\z})
        end
      end

      context 'and all the ROMs are here' do
        before { allow(File).to receive(:file?).and_return(true) }

        it 'has them, in the order of the names' do
          expect(described_class.chosen('pokemon-red,fairylake').map(&:name)).to eq(%w[pokemon-red fairylake])
        end
      end
    end
  end

  describe '#play' do
    subject(:workload) { described_class.new(name: 'a-game', rom: 'a.gb', warm_up_frames: 1, measured_frames: 1) }

    let(:frontend) { instance_double(FrameBenchmark::TimedFrontend) }
    let(:driver) { instance_double(Ruby::Gbc::Frontends::Driver, run: nil) }

    before do
      allow(Ruby::Gbc::Cartridge::Loader).to receive(:from_file).with('a.gb').and_return(cartridge)
      allow(Ruby::Gbc::Console).to receive(:new).and_call_original
      allow(Ruby::Gbc::Frontends::Driver).to receive(:new).and_return(driver)
    end

    context 'when the emulator is of before the Color, and has no models to choose from' do
      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(cgb_flag: 0xC0)) }

      before { hide_const('Ruby::Gbc::Models') }

      it 'plays the game on the only console there is' do
        workload.play(frontend, 'yjit')

        expect(Ruby::Gbc::Console).to have_received(:new).with(cartridge:)
      end
    end

    context 'when the emulator has models to choose from' do
      context 'and the game does not know the Color' do
        let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(cgb_flag: 0x00)) }

        it 'plays it on the DMG' do
          workload.play(frontend, 'yjit')

          expect(Ruby::Gbc::Console).to have_received(:new).with(cartridge:, model: Ruby::Gbc::Dmg)
        end
      end

      context 'and the game is made for the Color' do
        let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(cgb_flag: 0xC0)) }

        it 'plays it there' do
          workload.play(frontend, 'yjit')

          expect(Ruby::Gbc::Console).to have_received(:new).with(cartridge:, model: Ruby::Gbc::Cgb)
        end
      end
    end
  end

  describe '#script' do
    context 'when nobody has to press a button' do
      subject(:workload) { described_class.new(name: 'a-game', rom: 'a.gb', warm_up_frames: 1, measured_frames: 1) }

      it('holds none') { expect(workload.script.buttons_at(0)).to eq(0) }
    end

    context 'when there is a file with the name of the workload' do
      subject(:workload) do
        described_class.new(name: 'king-of-fighters-95', rom: 'a.gb', warm_up_frames: 1, measured_frames: 1)
      end

      it('holds what the file says') { expect(workload.script.buttons_at(400)).to eq(Ruby::Gbc::Joypad::START) }
    end
  end
end

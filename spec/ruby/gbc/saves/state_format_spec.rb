# frozen_string_literal: true

require 'digest'
require 'open3'
require 'ruby/gbc/saves'

RSpec.describe Ruby::Gbc::Saves::StateFormat do
  describe 'OUTSIDE_THE_CORE' do
    context 'when the whole program is loaded, and not only the core' do
      it 'has all that the core does not have, so that a change there keeps the states good', :aggregate_failures do
        added = 'core = Ruby::Gbc.constants; require "ruby/gbc/command_line"; puts Ruby::Gbc.constants - core'
        names, = Open3.capture2('ruby', '-Ilib', '-rruby/gbc', '-e', added)

        expect(names.split.map(&:to_sym)).to include(:ConfigFolder)
        expect(names.split.map(&:to_sym) - described_class::OUTSIDE_THE_CORE).to eq([])
      end
    end
  end

  describe '#rom_digest' do
    subject(:format) { described_class.new(cartridge:, model: Ruby::Gbc::Dmg) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

    it 'is the SHA-256 of the ROM, as text' do
      expect(format.rom_digest).to eq(Digest::SHA256.hexdigest(RomImage.build))
    end
  end

  describe '#encode' do
    subject(:format) { described_class.new(cartridge:, model: Ruby::Gbc::Dmg) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

    it 'starts with what the file is, and the version of the form' do
      bytes = format.encode(Ruby::Gbc::Console.new(cartridge:), saved_at: 1_800_000_000)

      expect(bytes.byteslice(0, 16)).to eq("ruby-gbc state\n\x01".b)
    end
  end

  describe '#restore' do
    subject(:format) { described_class.new(cartridge:, model: Ruby::Gbc::Cgb::NonCgbMode) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.counting_in_its_ram) }
    let(:console) { Ruby::Gbc::Console.new(cartridge:, model: Ruby::Gbc::Cgb::NonCgbMode) }
    let(:state) { format.encode(console, saved_at: 1_800_000_000) }

    context 'when the bytes are of something else' do
      it 'raises InvalidState' do
        expect { format.restore(console, 'a picture') }
          .to raise_error(Ruby::Gbc::Saves::InvalidState, 'not a state')
      end
    end

    context 'when there are no bytes' do
      it { expect { format.restore(console, '') }.to raise_error(Ruby::Gbc::Saves::InvalidState, 'not a state') }
    end

    context 'when the form is another' do
      before { state.setbyte(15, 2) }

      it 'raises InvalidState' do
        expect { format.restore(console, state) }
          .to raise_error(Ruby::Gbc::Saves::InvalidState, 'of another version')
      end
    end

    context 'when the header is cut' do
      it 'raises InvalidState' do
        expect { format.restore(console, state.byteslice(0, 50)) }
          .to raise_error(Ruby::Gbc::Saves::InvalidState, 'damaged')
      end
    end

    context 'when the state is of another game' do
      let(:other_cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(title: 'OTHER')) }
      let(:other_format) { described_class.new(cartridge: other_cartridge, model: Ruby::Gbc::Cgb::NonCgbMode) }

      it 'raises InvalidState' do
        expect { other_format.restore(console, state) }
          .to raise_error(Ruby::Gbc::Saves::InvalidState, 'of another game')
      end
    end

    context 'when the state is of the Color, and the console is the original' do
      let(:original_format) { described_class.new(cartridge:, model: Ruby::Gbc::Dmg) }

      it 'raises InvalidState' do
        expect { original_format.restore(Ruby::Gbc::Console.new(cartridge:), state) }
          .to raise_error(Ruby::Gbc::Saves::InvalidState, 'of the Color')
      end
    end

    context 'when the state is of the original, and the console is the Color' do
      let(:original_format) { described_class.new(cartridge:, model: Ruby::Gbc::Dmg) }
      let(:state_of_original) { original_format.encode(Ruby::Gbc::Console.new(cartridge:), saved_at: 1_800_000_000) }

      it 'raises InvalidState' do
        expect { format.restore(console, state_of_original) }
          .to raise_error(Ruby::Gbc::Saves::InvalidState, 'of the original')
      end
    end

    context 'when a table of the core changed since then' do
      before do
        state
        stub_const('Ruby::Gbc::Bus::DOTS_PER_SECOND', 1)
      end

      it 'raises InvalidState' do
        expect { described_class.new(cartridge:, model: Ruby::Gbc::Cgb::NonCgbMode).restore(console, state) }
          .to raise_error(Ruby::Gbc::Saves::InvalidState, 'of another version')
      end
    end

    context 'when the end of the file is missing' do
      it 'raises InvalidState, and the console is as it was', :aggregate_failures do
        cpu = console.cpu

        expect { format.restore(console, state.byteslice(0..-20)) }
          .to raise_error(Ruby::Gbc::Saves::InvalidState, 'damaged')
        expect(console.cpu).to be(cpu)
      end
    end

    context 'when the header is right but Ruby cannot read the rest' do
      let(:unreadable) { state.byteslice(0, described_class::HEADER_SIZE) + Zlib.deflate('nothing that Marshal wrote') }

      it 'raises InvalidState' do
        expect { format.restore(console, unreadable) }
          .to raise_error(Ruby::Gbc::Saves::InvalidState, 'unreadable')
      end
    end

    context 'when the header is right but the rest is not a console' do
      let(:something_else) { state.byteslice(0, described_class::HEADER_SIZE) + Zlib.deflate(Marshal.dump([1, 2])) }

      it 'raises InvalidState, and the console is as it was', :aggregate_failures do
        cpu = console.cpu

        expect { format.restore(console, something_else) }
          .to raise_error(Ruby::Gbc::Saves::InvalidState, 'unreadable')
        expect(console.cpu).to be(cpu)
      end
    end

    context 'when the state is of this game and this console' do
      it 'takes the console back, and gives when it was saved', :aggregate_failures do
        elapsed_dots = console.bus.elapsed_dots
        state
        console.run_frame

        expect(format.restore(console, state)).to eq(1_800_000_000)
        expect(console.bus.elapsed_dots).to eq(elapsed_dots)
      end
    end
  end
end

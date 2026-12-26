# frozen_string_literal: true

# https://gbdev.io/pandocs/Palettes.html#lcd-color-palettes-cgb-only
RSpec.describe Ruby::Gbc::Cgb::PaletteMemory do
  describe '#read' do
    subject(:palettes) { described_class.new(clock:, timing:, index_address: 0xFF68, first_byte: 0xAB) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 1000) }

    context 'when the address is that of the index' do
      let(:timing) { instance_double(Ruby::Gbc::Cgb::FrameTiming) }

      before { palettes.write(0xFF68, 0b1010_0001) }

      it('has the index and what follows a write, and 1 in the bit with no use') do
        expect(palettes.read(0xFF68)).to eq(0b1110_0001)
      end
    end

    context 'when the address is that of the bytes' do
      context 'but the PPU has the memory' do
        let(:timing) { instance_double(Ruby::Gbc::Cgb::FrameTiming, palettes_accessible?: false) }

        it { expect(palettes.read(0xFF69)).to eq(0xFF) }
      end

      context 'and the memory is free' do
        let(:timing) { instance_double(Ruby::Gbc::Cgb::FrameTiming, palettes_accessible?: true) }

        before { palettes.write(0xFF68, 0b1000_0000) }

        it 'is the byte of the index, which stays where it is', :aggregate_failures do
          expect(palettes.read(0xFF69)).to eq(0xAB)
          expect(palettes.read(0xFF68)).to eq(0b1100_0000)
          expect(timing).to have_received(:palettes_accessible?).with(1000)
        end
      end
    end
  end

  describe '#write' do
    subject(:palettes) do
      described_class.new(clock:, timing:, index_address: 0xFF6A, first_byte: 0x00) do |dot, place, colour|
        renderer.change_object_colour(dot, place, colour)
      end
    end

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 1000) }
    let(:renderer) { instance_double(Ruby::Gbc::Cgb::Renderer, change_object_colour: nil) }

    context 'when the PPU has the memory' do
      let(:timing) { instance_double(Ruby::Gbc::Cgb::FrameTiming) }

      before do
        allow(timing).to receive(:palettes_accessible?).and_return(false, true)
        palettes.write(0xFF6A, 0b1000_0101)
        palettes.write(0xFF6B, 0x12)
      end

      # The index moves on "even if the write fails due to CRAM being inaccessible"
      # (https://gbdev.io/pandocs/Palettes.html#ff69--bgpd-cgb-mode-only-background-palette-data).
      it 'loses the byte, and the index moves on', :aggregate_failures do
        expect(palettes.read(0xFF6A)).to eq(0b1100_0110)
        expect(renderer).not_to have_received(:change_object_colour)
      end
    end

    context 'when the memory is free' do
      let(:timing) { instance_double(Ruby::Gbc::Cgb::FrameTiming, palettes_accessible?: true) }

      context 'and the index has to stay' do
        before { palettes.write(0xFF6A, 0b0000_0101) }

        it 'keeps the byte, and the index', :aggregate_failures do
          palettes.write(0xFF6B, 0x12)

          expect(palettes.read(0xFF6B)).to eq(0x12)
          expect(palettes.read(0xFF6A)).to eq(0b0100_0101)
        end
      end

      # A colour has two bytes, the low one first, and 15 bits.
      context 'and the index has to move on' do
        before { palettes.write(0xFF6A, 0b1000_0110) }

        it 'tells the colour at each of its bytes: the dot, its place, and the 15 bits', :aggregate_failures do
          palettes.write(0xFF6B, 0x34)
          palettes.write(0xFF6B, 0xF2)

          expect(renderer).to have_received(:change_object_colour).with(1000, 3, 0x0034).ordered
          expect(renderer).to have_received(:change_object_colour).with(1000, 3, 0x7234).ordered
        end
      end

      context 'and the index is the last one, and has to move on' do
        before { palettes.write(0xFF6A, 0b1011_1111) }

        it 'goes back to the first' do
          palettes.write(0xFF6B, 0x12)

          expect(palettes.read(0xFF6A)).to eq(0b1100_0000)
        end
      end
    end
  end

  describe '#palette' do
    subject(:palettes) { described_class.new(clock:, timing:, index_address: 0xFF68, first_byte: 0xFF) { nil } }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 1000) }
    let(:timing) { instance_double(Ruby::Gbc::Cgb::FrameTiming, palettes_accessible?: true) }

    before do
      palettes.write(0xFF68, 0b1000_0000 | 8)
      [0x34, 0x12, 0x78, 0x56, 0x01, 0x80].each { |byte| palettes.write(0xFF69, byte) }
    end

    it('has the four colours of a palette, of 15 bits each') do
      expect(palettes.palette(1)).to eq([0x1234, 0x5678, 0x0001, 0x7FFF])
    end
  end
end

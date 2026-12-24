# frozen_string_literal: true

require 'chunky_png'
require 'ruby/gbc/frontends/png'

# The files are read back by another program, `chunky_png`, which also checks the checksum of each chunk.
RSpec.describe Ruby::Gbc::Frontends::Png do
  describe '.encode' do
    subject(:picture) { ChunkyPNG::Image.from_blob(described_class.encode(frame_buffer)) }

    # Bits 0 to 4 are red, 5 to 9 green, and 10 to 14 blue: https://gbdev.io/pandocs/Palettes.html
    context 'when the first pixels have one channel each' do
      let(:frame_buffer) { [0b00000_00000_11111, 0b00000_11111_00000, 0b11111_00000_00000] + Array.new(23_037, 0) }

      it 'has the size of the screen, and each colour in its place', :aggregate_failures do
        expect(picture).to have_attributes(width: 160, height: 144)
        expect(picture.pixels.first(4)).to eq([0xFF0000FF, 0x00FF00FF, 0x0000FFFF, 0x000000FF])
      end
    end

    # The same colours that the suites expect: (level << 3) | (level >> 2)
    # (https://github.com/c-sp/game-boy-test-roms/blob/master/src/howto/blargg.md).
    context 'when the pixels are the four greys of the DMG' do
      let(:frame_buffer) { Ruby::Gbc::Dmg::GREY_SHADES * (160 * 144 / 4) }

      it 'goes from pure white to pure black' do
        expect(picture.pixels.first(4)).to eq([0xFFFFFFFF, 0xADADADFF, 0x525252FF, 0x000000FF])
      end
    end

    context 'when only the last pixel of a line and the first of the next are not black' do
      let(:frame_buffer) { Array.new(160 * 144, 0).tap { |pixels| pixels[319] = pixels[320] = 0x7FFF } }

      it 'has them at the end and at the start of a row', :aggregate_failures do
        expect(picture[159, 1]).to eq(0xFFFFFFFF)
        expect(picture[0, 2]).to eq(0xFFFFFFFF)
        expect(picture.pixels.count(0x000000FF)).to eq((160 * 144) - 2)
      end
    end
  end
end

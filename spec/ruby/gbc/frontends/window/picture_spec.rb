# frozen_string_literal: true

require 'ruby/gbc/frontends/png'
require 'ruby/gbc/frontends/window'
require 'chunky_png'

RSpec.describe Ruby::Gbc::Frontends::Window::Picture, :window do
  describe '.new' do
    around { |example| HiddenWindow.open { example.run } }

    context 'when the graphics card does not take the shader' do
      it 'raises NotAvailable' do
        expect { described_class.new(shader: 'nonsense') }
          .to raise_error(Ruby::Gbc::Frontends::Window::NotAvailable, /shader/)
      end
    end
  end

  # The numbers are those of SameBoy (`GB_convert_rgb15`, in its mode `MODERN_BALANCED`), with a curve for each channel
  # and some of the blue in the green: https://github.com/LIJI32/SameBoy/blob/master/Core/display.c
  describe '#correct_colours' do
    subject(:picture) { described_class.new }

    around { |example| HiddenWindow.open { example.run } }

    after { picture.close }

    it 'draws again the colours as they are, when they are not wanted corrected any more' do
      [true, false].each { |wanted| picture.correct_colours(wanted) }
      rows = DrawnPixels.new(width: 160, height: 144).rows { picture.draw([0x7C00] * 23_040, scale: 1) }

      expect(rows).to eq([[[0, 0, 255]] * 160] * 144)
    end

    it 'draws from then on what the screen of a Color would show' do
      colours = [0x7FFF, 0x0000, 0x001F, 0x03E0, 0x7C00, 0x4210]
      picture.correct_colours(true)
      rows = DrawnPixels.new(width: 160, height: 144).rows { picture.draw(colours + ([0] * 23_034), scale: 1) }

      expect(rows.first.first(6))
        .to eq([[255, 255, 255], [0, 0, 0], [255, 0, 0], [0, 213, 0], [0, 107, 255], [161, 161, 161]])
    end
  end

  describe '#draw' do
    subject(:picture) { described_class.new }

    around { |example| HiddenWindow.open { example.run } }

    after { picture.close }

    # The PNG file is the reference: its colours have specs of their own.
    context 'when the picture has each of the 32768 colours, at scale 1' do
      let(:halves) { (0..0x7FFF).each_slice(23_040).map { |colours| colours + Array.new(23_040 - colours.size, 0) } }

      it 'draws them as they are in the PNG file' do
        drawn = halves.map { |half| DrawnPixels.new(width: 160, height: 144).rows { picture.draw(half, scale: 1) } }
        saved = halves.map do |half|
          image = ChunkyPNG::Image.from_blob(Ruby::Gbc::Frontends::Png.encode(half))
          image.pixels.map { |colour| ChunkyPNG::Color.to_truecolor_bytes(colour) }.each_slice(160).to_a
        end

        expect(drawn).to eq(saved)
      end
    end

    context 'when the scale is 3' do
      let(:frame_buffer) { [0x001F, 0x7FFF] * 11_520 }

      it 'draws each pixel as a square of 3 by 3, with no colour between two of them' do
        rows = DrawnPixels.new(width: 480, height: 432).rows { picture.draw(frame_buffer, scale: 3) }
        two_pixels = Array.new(3, [255, 0, 0]) + Array.new(3, [255, 255, 255])

        expect(rows).to eq([two_pixels * 80] * 432)
      end
    end
  end
end

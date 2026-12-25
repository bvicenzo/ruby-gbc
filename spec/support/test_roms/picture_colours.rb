# frozen_string_literal: true

require 'chunky_png'

module TestRoms
  # How the colours of a screen are compared with those of the picture of a suite. Each of these takes a colour of the
  # frame buffer, or a pixel of the PNG file, and gives the same value for both when they are the same colour. It also
  # says the name of such a value, and the pixel to save it with.
  module PictureColours
    # `model` is the console, and Gambatte's pictures are not like those of the other suites.
    def self.for(model, rom_path)
      return Shades.new if model == Ruby::Gbc::Dmg

      Colours.new(rom_path.include?('/gambatte/') ? Colours::OF_GAMBATTE : Colours::OF_THE_OTHERS)
    end

    # The colours of the Color, as pixels of a PNG file.
    class Colours
      # How a suite turns the 5 bits of red, green and blue into a pixel (docs/test-roms.md, The suites).
      OF_THE_OTHERS = ->(*channels) { channels.map { |channel| (channel << 3) | (channel >> 2) } }
      OF_GAMBATTE = ->(red, green, blue) {
        [((red * 13) + (green * 2) + blue) / 2, ((green * 3) + blue) * 2, ((red * 3) + (green * 2) + (blue * 11)) / 2]
      }

      def self.channels_of(colour) = [0, 5, 10].map { |position| (colour >> position) & 0b11111 }

      def initialize(conversion)
        @conversion = conversion
      end

      def of_screen(colour) = ChunkyPNG::Color.rgb(*@conversion.call(*self.class.channels_of(colour)))

      def of_picture(pixel) = pixel

      def name_of(pixel) = ChunkyPNG::Color.to_hex(pixel, false)

      def pixel_of(pixel) = pixel
    end

    # The shades of the DMG, as the numbers 0 to 3, from white to black. A frame buffer has no exact equal for the two
    # in the middle, so what is compared is the shade and not the colour (docs/architecture.md, Frame buffer contract).
    class Shades
      LEVELS = [0xFF, 0xAA, 0x55, 0x00].freeze
      NAMES = ['white', 'light grey', 'dark grey', 'black'].freeze

      # The shade of each pixel in the pictures of the DMG, which are in greys.
      OF_PIXELS = LEVELS.each_with_index.to_h { |level, shade| [ChunkyPNG::Color.grayscale(level), shade] }.freeze

      def of_screen(colour) = Ruby::Gbc::Dmg::GREY_SHADES.index(colour)

      # There is none for a colour that the console does not have.
      def of_picture(pixel) = OF_PIXELS[pixel]

      def name_of(shade) = NAMES[shade]

      def pixel_of(shade) = ChunkyPNG::Color.grayscale(LEVELS[shade])
    end
  end
end

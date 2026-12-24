# frozen_string_literal: true

module Ruby
  module Gbc
    class Ppu
      # Decides which colour each pixel gets, between the background and the objects, and puts it in the picture. The
      # window counts as background here. The renderer says when each pixel comes out.
      class PixelMixer
        # https://gbdev.io/pandocs/LCDC.html#lcdc0--bg-and-window-enablepriority
        BACKGROUND_ENABLE = Bits::BIT_0
        # https://gbdev.io/pandocs/LCDC.html#lcdc1--obj-enable
        OBJECTS_ENABLE = Bits::BIT_1

        PIXEL_MASK = BackgroundFetcher::PIXEL_MASK

        # A palette in which each colour number has the shade of the same number, from white to black.
        SHADES_IN_ORDER = 0b11_10_01_00

        # `object_line` has the objects of the line that is being drawn. The others are registers: `control` is LCDC,
        # and the palettes start with the shades in order.
        def initialize(picture:, object_line:, control: BACKGROUND_ENABLE)
          @picture = picture
          @object_line = object_line
          @object_pixels = object_line.pixels
          @colours = picture.background_colours
          @object_colours = picture.object_colours
          self.control = control
          self.background_palette = SHADES_IN_ORDER
          @object_palettes = Array.new(Picture::OBJECT_PALETTES, SHADES_IN_ORDER)
        end

        # LCDC says which of the two are on. With the background off, all of it is of the colour number 0.
        def control=(value)
          @background = (value & BACKGROUND_ENABLE) != 0 # glossary: flag-set
          @objects = (value & OBJECTS_ENABLE) != 0 # glossary: flag-set
        end

        def background_palette=(value)
          @background_palette = value
          @picture.background_palette = value
        end

        # `number` is 0 or 1.
        def change_object_palette(number, value)
          @object_palettes[number] = value
          @picture.change_object_palette(number, value)
        end

        # For one dot, a new value and the old one are on the wires together, and the picture has the bits of both
        # (plan 11, decision 4). The value itself comes after it, by the methods above. In LCDC, only the bit of the
        # background is like that.
        def join_control(value)
          @background = true if (value & BACKGROUND_ENABLE) != 0 # glossary: flag-set
        end

        def join_background_palette(value)
          @picture.background_palette = @background_palette | value # glossary: bits-on
        end

        def join_object_palette(number, value)
          @picture.change_object_palette(number, @object_palettes[number] | value) # glossary: bits-on
        end

        # Whether no object is in the 8 columns from this one on, so that `put_tile` can be used.
        def free_tile?(column) = @object_line.empty? || @object_line.free?(column)

        # Takes the colour number of the background. The object's pixel goes in its place, unless there is none or the
        # background goes over it (https://gbdev.io/pandocs/OAM.html#byte-3--attributesflags).
        def put_pixel(line, column, colour_number)
          colour_number = 0 unless @background
          object_pixel = @objects ? @object_pixels[column + ObjectLine::COLUMNS_BEFORE_SCREEN] : 0
          hidden = object_pixel.zero? || (object_pixel >= ObjectLine::BEHIND && colour_number != 0)

          colour = hidden ? @colours[colour_number] : @object_colours[object_pixel & ObjectLine::COLOUR_MASK]

          @picture.drawn_frame[(line * Picture::WIDTH) + column] = colour
        end

        # Takes 8 pixels of the background, with 2 bits for each, the leftmost at the top.
        # rubocop:disable-next Metrics/AbcSize
        def put_tile(line, column, pixels)
          frame = @picture.drawn_frame
          colours = @colours
          pixels = 0 unless @background
          place = (line * Picture::WIDTH) + column
          frame[place] = colours[pixels >> 14] # glossary: bit-field
          frame[place + 1] = colours[(pixels >> 12) & PIXEL_MASK] # glossary: bit-field
          frame[place + 2] = colours[(pixels >> 10) & PIXEL_MASK] # glossary: bit-field
          frame[place + 3] = colours[(pixels >> 8) & PIXEL_MASK] # glossary: bit-field
          frame[place + 4] = colours[(pixels >> 6) & PIXEL_MASK] # glossary: bit-field
          frame[place + 5] = colours[(pixels >> 4) & PIXEL_MASK] # glossary: bit-field
          frame[place + 6] = colours[(pixels >> 2) & PIXEL_MASK] # glossary: bit-field
          frame[place + 7] = colours[pixels & PIXEL_MASK] # glossary: low-bits
        end
      end
    end
  end
end

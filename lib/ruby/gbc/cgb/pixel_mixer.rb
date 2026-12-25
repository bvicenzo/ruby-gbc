# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # Mixes the pixels in CGB mode, with the 8 palettes of the background and the 8 of the objects
      # (https://gbdev.io/pandocs/Palettes.html#lcd-color-palettes-cgb-only).
      class PixelMixer < Ppu::PixelMixer
        COLOURS_PER_PALETTE = PaletteMemory::COLOURS_PER_PALETTE

        # The colours of `PaletteMemory` before anybody writes there: the boot ROM leaves the background white, and those
        # of the objects are of no use yet (https://gbdev.io/pandocs/Palettes.html#lcd-color-palettes-cgb-only).
        FIRST_BACKGROUND_COLOUR = 0x7FFF
        FIRST_OBJECT_COLOUR = 0x0000
        ONLY_BLACK = Array.new(PaletteMemory::COLOURS, 0x0000).freeze

        # The colours of a tile are copied in two halves of 4 pixels. There are only 256 different ones for each palette,
        # so they are soon all ready again after a colour changes.
        HALF_WIDTH = TILE_WIDTH / 2
        HALF_BITS = HALF_WIDTH * BackgroundFetcher::BITS_PER_PIXEL
        DIFFERENT_HALVES = 1 << HALF_BITS
        HALF_MASK = DIFFERENT_HALVES - 1
        # How far each pixel of a half is from the lowest bits.
        HALF_SHIFTS = PIXEL_SHIFTS.last(HALF_WIDTH).freeze

        def initialize(...)
          @tile_colours = Array.new(PaletteMemory::COLOURS, FIRST_BACKGROUND_COLOUR)
          @colours_of_objects = Array.new(PaletteMemory::COLOURS, FIRST_OBJECT_COLOUR)
          @ready_halves_by_palette = Array.new(PaletteMemory::PALETTES) { Array.new(DIFFERENT_HALVES) }
          super
          self.tile_attributes = 0
        end

        # Those of the tile whose pixels come next.
        def tile_attributes=(attributes)
          palette = attributes & BackgroundFetcher::PALETTE_MASK # glossary: low-bits
          @first_colour = palette * COLOURS_PER_PALETTE
          @ready_halves = @ready_halves_by_palette[palette]
          @tile_over_objects = (attributes & BackgroundFetcher::OVER_OBJECTS) != 0 # glossary: flag-set
        end

        # `place` is that of the colour among the `PaletteMemory::COLOURS`.
        def change_background_colour(place, colour)
          @tile_colours[place] = colour
          @ready_halves_by_palette[place / COLOURS_PER_PALETTE].fill(nil)
        end

        def change_object_colour(place, colour)
          @colours_of_objects[place] = colour
        end

        # The PPU cannot reach the colours, so every pixel is black until `show_colours`. No colour changes meanwhile.
        def hide_colours
          @hidden_tile_colours = @tile_colours.dup
          @hidden_colours_of_objects = @colours_of_objects.dup
          replace_colours(ONLY_BLACK, ONLY_BLACK)
        end

        def show_colours
          replace_colours(@hidden_tile_colours, @hidden_colours_of_objects)
        end

        # The palettes of the DMG do nothing in this mode.
        def background_palette=(_value); end
        def change_object_palette(_number, _value); end

        # Three bits say who is in front where both have a pixel. That of LCDC, which on the DMG turns the background
        # off, here gives the objects the front everywhere. With it on, the background is in front if its tile or the
        # object asks for it (https://gbdev.io/pandocs/Tile_Maps.html#bg-to-obj-priority-in-cgb-mode).
        def put_pixel(line, column, colour_number)
          object_pixel = @objects ? @object_pixels[column + ObjectLine::COLUMNS_BEFORE_SCREEN] : 0
          colour =
            if object_pixel.zero? || (colour_number != 0 && background_in_front?(object_pixel))
              @tile_colours[@first_colour + colour_number]
            else
              @colours_of_objects[object_pixel & ObjectLine::COLOUR_MASK] # glossary: low-bits
            end

          @picture.drawn_frame[(line * Ppu::Picture::WIDTH) + column] = colour
        end

        def put_tile(line, column, pixels)
          left_half = pixels >> HALF_BITS # glossary: bit-field
          right_half = pixels & HALF_MASK # glossary: low-bits
          place = (line * Ppu::Picture::WIDTH) + column
          frame = @picture.drawn_frame

          frame[place, HALF_WIDTH] = @ready_halves[left_half] || prepare_half(left_half)
          frame[place + HALF_WIDTH, HALF_WIDTH] = @ready_halves[right_half] || prepare_half(right_half)
        end

        private

        def replace_colours(of_tiles, of_objects)
          @tile_colours.replace(of_tiles)
          @colours_of_objects.replace(of_objects)
          @ready_halves_by_palette.each { |halves| halves.fill(nil) }
        end

        def background_in_front?(object_pixel)
          @background && (@tile_over_objects || (object_pixel & ObjectLine::BEHIND) != 0) # glossary: flag-set
        end

        def prepare_half(pixels)
          @ready_halves[pixels] = HALF_SHIFTS
            .map { |shift| @tile_colours[@first_colour + ((pixels >> shift) & PIXEL_MASK)] } # glossary: bit-field
            .freeze
        end
      end
    end
  end
end

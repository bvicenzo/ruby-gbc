# frozen_string_literal: true

module Ruby
  module Gbc
    class Ppu
      # The picture: 160 × 144 colours, row by row (docs/architecture.md, Frame buffer contract). There are two, so that
      # who shows the picture always has a whole one: `frame_buffer` is the last that ended, and `drawn_frame` the one
      # that is being drawn.
      class Picture
        WIDTH = 160
        HEIGHT = FrameTiming::VISIBLE_LINES
        # A palette has 2 bits for each of the 4 colour numbers (https://gbdev.io/pandocs/Palettes.html).
        SHADE_MASK = 0b11
        COLOURS_PER_PALETTE = 4
        OBJECT_PALETTES = 2
        WHITE = 0

        attr_reader :frame_buffer, :drawn_frame

        # The colour of each colour number of the background. It is always the same Array, so that the renderer can keep
        # it.
        attr_reader :background_colours

        # The same for the objects: the 4 colours of the first palette, and then those of the second.
        attr_reader :object_colours

        # `shades` has the colours of white, light grey, dark grey and black.
        def initialize(shades:)
          @shades = shades
          @frame_buffer = Array.new(WIDTH * HEIGHT, shades[WHITE])
          @drawn_frame = Array.new(WIDTH * HEIGHT, shades[WHITE])
          @background_colours = shades.dup
          @object_colours = shades * OBJECT_PALETTES
        end

        # A palette is written much less often than a pixel is drawn, so its colours are looked up here.
        def background_palette=(value)
          @background_colours[0] = @shades[value & SHADE_MASK] # glossary: low-bits
          @background_colours[1] = @shades[(value >> 2) & SHADE_MASK] # glossary: bit-field
          @background_colours[2] = @shades[(value >> 4) & SHADE_MASK] # glossary: bit-field
          @background_colours[3] = @shades[(value >> 6) & SHADE_MASK] # glossary: bit-field
        end

        # `number` is 0 for the first palette of the objects, and 1 for the second.
        def change_object_palette(number, value)
          first = number * COLOURS_PER_PALETTE
          @object_colours[first] = @shades[value & SHADE_MASK] # glossary: low-bits
          @object_colours[first + 1] = @shades[(value >> 2) & SHADE_MASK] # glossary: bit-field
          @object_colours[first + 2] = @shades[(value >> 4) & SHADE_MASK] # glossary: bit-field
          @object_colours[first + 3] = @shades[(value >> 6) & SHADE_MASK] # glossary: bit-field
        end

        # The next frame is drawn over the one before the last. It gives nothing back, because a double assignment at
        # the end of a method makes an Array.
        def complete
          @drawn_frame, @frame_buffer = @frame_buffer, @drawn_frame
          nil
        end

        # For the frames in which the screen shows nothing.
        def complete_blank
          @drawn_frame.fill(@shades[WHITE])
          complete
        end
      end
    end
  end
end

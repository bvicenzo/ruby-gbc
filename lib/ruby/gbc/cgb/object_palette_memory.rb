# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # The colours of the objects.
      class ObjectPaletteMemory < PaletteMemory
        # The boot ROM leaves them as they are, which is random, but for the first byte, which is 0. So here all are
        # (https://gbdev.io/pandocs/Palettes.html#ff6aff6b--obpi-obpd-cgb-mode-only-obj-palette-index-obj-palette-data).
        FIRST_BYTE = 0x00

        def initialize(clock:, timing:, renderer:)
          super(clock:, timing:, index_address: OBJECT_COLOUR_INDEX, first_byte: FIRST_BYTE)
          @renderer = renderer
        end

        private

        def tell(dot, place, colour) = @renderer.change_object_colour(dot, place, colour)
      end
    end
  end
end

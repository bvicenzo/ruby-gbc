# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # The colours of the background.
      class BackgroundPaletteMemory < PaletteMemory
        # The boot ROM leaves every colour white (https://gbdev.io/pandocs/Palettes.html#lcd-color-palettes-cgb-only).
        FIRST_BYTE = 0xFF

        def initialize(clock:, timing:, renderer:)
          super(clock:, timing:, index_address: BACKGROUND_COLOUR_INDEX, first_byte: FIRST_BYTE)
          @renderer = renderer
        end

        private

        def tell(dot, place, colour) = @renderer.change_background_colour(dot, place, colour)
      end
    end
  end
end

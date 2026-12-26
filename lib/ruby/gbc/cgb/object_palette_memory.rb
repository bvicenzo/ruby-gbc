# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # The colours of the objects.
      class ObjectPaletteMemory < PaletteMemory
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

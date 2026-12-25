# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # The queue in CGB mode. All its pixels are of one tile, so when another tile comes in, it tells the mixer the
      # attributes of that one.
      class ColourPixelQueue < PixelQueue
        def initialize(fetcher, mixer)
          super(fetcher)
          @mixer = mixer
        end

        def fill
          super
          @mixer.tile_attributes = @fetcher.attributes
        end

        def next_tile(line, position)
          super
          @mixer.tile_attributes = @fetcher.attributes
        end
      end
    end
  end
end

# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # Reads the objects of a line, in both modes of the Color. It reads them even when LCDC hides them, so they take
      # their time all the same. No document says so: Gambatte's `sprites` measure it
      # (https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests/sprites).
      class ObjectReader < Ppu::ObjectReader
        # `fetcher` is the one of the background, which shares with the objects the way to the video RAM.
        def initialize(fetcher:, **)
          super(**)
          @fetcher = fetcher
        end

        # Whoever mixes the pixels hides those of the objects.
        def enabled=(_enabled)
          @enabled = true
        end

        private

        def lay(last_byte)
          @fetcher.last_byte = last_byte
          super
        end
      end
    end
  end
end

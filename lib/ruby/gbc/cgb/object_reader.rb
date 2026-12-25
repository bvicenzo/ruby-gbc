# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # Reads the objects of a line, in both modes of the Color. The last byte that it reads stays on the way to the video
      # RAM, where the fetcher may find it.
      class ObjectReader < Ppu::ObjectReader
        # `fetcher` is the one of the background, which shares with the objects the way to the video RAM.
        def initialize(fetcher:, **)
          super(**)
          @fetcher = fetcher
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

# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # Reads the objects in CGB mode: their tiles may be of the second bank
      # (https://gbdev.io/pandocs/OAM.html#byte-3--attributesflags), and the line needs to know where they are in OAM.
      class ColourObjectReader < ObjectReader
        TILE_BANK = BackgroundFetcher::TILE_BANK
        SECOND_BANK = BackgroundFetcher::SECOND_BANK

        private

        def lay(last_byte)
          @fetcher.last_byte = last_byte
          colour_numbers = @low_bits + BackgroundFetcher::HIGH_BITS[last_byte]

          @line.lay(@next_column, colour_numbers, @attributes, @search.addresses[@place])
        end

        def row_address
          return super if (@attributes & TILE_BANK) == 0 # glossary: flag-clear

          super + SECOND_BANK
        end
      end
    end
  end
end

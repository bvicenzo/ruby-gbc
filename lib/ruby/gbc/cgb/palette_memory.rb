# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # The colours of the background, or those of the objects: 8 palettes of 4 colours, with two bytes each. A program
      # reaches them through two registers, one with the index of a byte and the next with the byte itself
      # (https://gbdev.io/pandocs/Palettes.html#lcd-color-palettes-cgb-only).
      class PaletteMemory
        PALETTES = 8
        COLOURS_PER_PALETTE = 4
        COLOURS = PALETTES * COLOURS_PER_PALETTE
        BYTES_PER_COLOUR = 2
        SIZE = COLOURS * BYTES_PER_COLOUR

        INDEX_MASK = SIZE - 1
        # The bit of the first register that makes the index move on after each write to the second.
        INCREMENT = Bits::BIT_7
        UNUSED_INDEX_BIT = Bits::BIT_6
        # 5 bits for each of red, green and blue, from the lowest. The last bit has no use.
        COLOUR_MASK = 0b0111_1111_1111_1111

        # `clock` answers `elapsed_dots`, and `timing` says when the PPU has the memory. The register of the index is at
        # `index_address`. All the bytes start as `first_byte`. The block gets each change: the dot, the place of the
        # colour among the `COLOURS`, and the colour.
        def initialize(clock:, timing:, index_address:, first_byte:, &on_change)
          @clock = clock
          @timing = timing
          @index_address = index_address
          @on_change = on_change
          @bytes = Array.new(SIZE, first_byte)
          @index = 0
          @increment = 0
        end

        # Reading never moves the index.
        def read(address)
          return UNUSED_INDEX_BIT | @increment | @index if address == @index_address # glossary: bits-on

          accessible? ? @bytes[@index] : Bits::BYTE_MASK
        end

        # The index moves on even if the byte is lost, because the PPU had the memory.
        def write(address, value)
          return choose(value) if address == @index_address

          keep(value) if accessible?
          @index = (@index + 1) & INDEX_MASK if @increment.positive? # glossary: low-bits
        end

        # The colours of one of the palettes, from 0 to 7.
        def palette(number)
          Array.new(COLOURS_PER_PALETTE) { |place| colour_at((number * COLOURS_PER_PALETTE) + place) }
        end

        private

        def choose(value)
          @index = value & INDEX_MASK # glossary: low-bits
          @increment = value & INCREMENT # glossary: keep-bits
        end

        def accessible? = @timing.palettes_accessible?(@clock.elapsed_dots)

        def keep(byte)
          @bytes[@index] = byte
          place = @index / BYTES_PER_COLOUR

          @on_change.call(@clock.elapsed_dots, place, colour_at(place))
        end

        def colour_at(place)
          low_byte, high_byte = @bytes[place * BYTES_PER_COLOUR, BYTES_PER_COLOUR]

          ((high_byte << 8) | low_byte) & COLOUR_MASK # glossary: combine-bytes, low-bits
        end
      end
    end
  end
end

# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # Reads the tiles of the background and of the window with their attributes: a byte for each tile of a map, with
      # its palette, its bank, whether it is flipped, and whether it goes over the objects
      # (https://gbdev.io/pandocs/Tile_Maps.html#bg-map-attributes-cgb-mode-only).
      class BackgroundFetcher < Ppu::BackgroundFetcher
        # The attributes are at the same address of the second bank, and so is a tile of that bank.
        SECOND_BANK = Ppu::VideoMemory::SIZE

        PALETTE_MASK = 0b0000_0111
        TILE_BANK = Bits::BIT_3
        FLIPPED_SIDE_TO_SIDE = Bits::BIT_5
        FLIPPED_UPSIDE_DOWN = Bits::BIT_6
        OVER_OBJECTS = Bits::BIT_7

        # A tile has two bytes for each of its 8 rows. With these bits of an address inverted, the first row becomes the
        # last.
        ROW_ADDRESS_MASK = ROW_IN_TILE_MASK * 2

        # The lists of the DMG for the same byte with its bits in the other order, for a tile flipped side to side.
        FLIPPED_LOW_BITS = Array.new(256) { |byte| LOW_BITS[(0..7).sum { |bit| byte[bit] << (7 - bit) }] }.freeze
        FLIPPED_HIGH_BITS = FLIPPED_LOW_BITS.map { |spread| spread * 2 }.freeze

        # Those of the last tile that was read.
        attr_reader :attributes

        # The last byte in the way between the video RAM and the PPU, as far as somebody can see it: the second one of
        # the last object, or one that a change of TILE_SEL kept from arriving.
        attr_writer :last_byte

        def initialize(...)
          @attributes = 0
          @last_byte = 0
          @row_flip = 0
          @bank = 0
          @low_spread = LOW_BITS
          @high_spread = HIGH_BITS
          super
        end

        # LCDC will change to this value in the next dot. A read that ends in this one goes wrong if the change is of
        # TILE_SEL. No document says why. It is what Mealybug's `m3_lcdc_tile_sel_change` and
        # `m3_lcdc_tile_sel_win_change` show
        # (https://github.com/mattcurrie/mealybug-tearoom-tests/blob/master/the-comprehensive-game-boy-ppu-documentation.md).
        def coming_control=(value)
          selected = (value & TILES_SELECT) != 0 # glossary: flag-set

          @selection_ending = @selected && !selected
          @selection_starting = !@selected && selected
        end

        def control=(value)
          super
          @selected = (value & TILES_SELECT) != 0 # glossary: flag-set
          @selection_ending = false
          @selection_starting = false
        end

        def fetch_row(line, position)
          fetch_tile(line, position)
          address = row_address(line)

          @row = @high_spread[@video_bytes[address + 1]] + @low_spread[@video_bytes[address]]
        end

        def fetch_low(line)
          @low_bits = @low_spread[byte_at(row_address(line))]
        end

        def fetch_high(line)
          @row = @high_spread[byte_at(row_address(line) + 1)] + @low_bits
        end

        private

        # The number of the tile and its attributes. Most tiles have those of the one before.
        def read_entry(address)
          super
          attributes = @video_bytes[address + SECOND_BANK]
          use_attributes(attributes) if attributes != @attributes
        end

        def use_attributes(attributes)
          @attributes = attributes
          @bank = (attributes & TILE_BANK) == 0 ? 0 : SECOND_BANK # glossary: flag-clear
          @row_flip = (attributes & FLIPPED_UPSIDE_DOWN) == 0 ? 0 : ROW_ADDRESS_MASK # glossary: flag-clear
          flipped = (attributes & FLIPPED_SIDE_TO_SIDE) != 0 # glossary: flag-set
          @low_spread = flipped ? FLIPPED_LOW_BITS : LOW_BITS
          @high_spread = flipped ? FLIPPED_HIGH_BITS : HIGH_BITS
        end

        def row_address(line) = (super ^ @row_flip) + @bank

        # When TILE_SEL goes off, the number of the tile comes instead of the byte, unless both ways of counting the
        # tiles have that one. When it goes on, the byte before it comes again.
        def byte_at(address)
          return @last_byte if @selection_starting
          return @video_bytes[address] unless @selection_ending

          @last_byte = @video_bytes[address]
          @tile < FIRST_SHARED_TILE ? @tile : @last_byte
        end
      end
    end
  end
end

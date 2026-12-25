# frozen_string_literal: true

module Ruby
  module Gbc
    module Dmg
      # What the boot ROM leaves in video RAM: the logo that falls down the screen when the console is turned on, and
      # the registered sign after it (https://gbdev.gg8.se/wiki/articles/Gameboy_Bootstrap_ROM). Most games clear it, but
      # some programs count on it.
      #
      # The logo is not ours to keep: it is in the header of every cartridge, and is unpacked from there, as the boot ROM
      # does (https://gbdev.io/pandocs/The_Cartridge_Header.html#0104-0133--nintendo-logo).
      module BootLogo
        SIZE = 48
        # The tile 0 stays empty.
        FIRST_TILE = 1
        # Each byte of the logo is one half of a tile: 2 rows of 4 pixels, which become 4 rows of 8.
        BYTES_PER_TILE = 2
        TILES = SIZE / BYTES_PER_TILE
        TILES_PER_ROW = TILES / 2

        SIGN = [0x3C, 0x42, 0xB9, 0xA5, 0xB9, 0xA5, 0x42, 0x3C].freeze
        SIGN_TILE = FIRST_TILE + TILES

        TILE_SIZE = 16
        # Where the first map is in video RAM, and where the logo is in it: from the 5th column of the 9th row on.
        MAP = 0x1800
        TILES_PER_MAP_ROW = 32
        FIRST_PLACE = MAP + (8 * TILES_PER_MAP_ROW) + 4

        # The 8 KiB of video RAM, for the bytes of a ROM.
        def self.video_bytes(rom) = tiles(rom).tap { |bytes| put_in_map(bytes) }

        # The same with an empty map, so that the tiles are there and not on the screen.
        def self.tiles(rom)
          bytes = Array.new(Ppu::VideoMemory::SIZE, 0)
          rows = rom[Cartridge::Header::LOGO_ADDRESS, SIZE].flat_map { |byte| rows_of(byte) } + SIGN
          # A row of a tile has two bytes, and only the first is used.
          rows.each_with_index { |row, place| bytes[(FIRST_TILE * TILE_SIZE) + (place * 2)] = row }

          bytes
        end

        # Each half of a byte is one row of 4 pixels. It becomes two equal rows of 8.
        def self.rows_of(byte)
          [byte >> 4, byte & Bits::LOW_NIBBLE_MASK].flat_map { |half| [widen(half)] * 2 }
        end
        private_class_method :rows_of

        # The 4 bits, each of them twice.
        def self.widen(half) = (0..3).sum { |bit| half[bit] * (0b11 << (bit * 2)) }
        private_class_method :widen

        def self.put_in_map(bytes)
          TILES_PER_ROW.times do |column|
            bytes[FIRST_PLACE + column] = FIRST_TILE + column
            bytes[FIRST_PLACE + TILES_PER_MAP_ROW + column] = FIRST_TILE + TILES_PER_ROW + column
          end
          bytes[FIRST_PLACE + TILES_PER_ROW] = SIGN_TILE
        end
        private_class_method :put_in_map
      end
    end
  end
end

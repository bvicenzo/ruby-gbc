# frozen_string_literal: true

module Ruby
  module Gbc
    module Mappers
      # The first mapper chip, which swaps the 16 KiB at $4000-$7FFF (https://gbdev.io/pandocs/MBC1.html). A game talks
      # to it by writing to the addresses of the ROM. So far it has the choice of one of 32 banks, and one bank of RAM;
      # plan 08 adds the second register, for larger memories.
      class Mbc1
        ROM_BANK_SIZE = 16 * KIBIBYTE
        # The ROM is seen through two windows of the size of a bank.
        WINDOW_ADDRESS_WIDTH = 14
        WINDOW_ADDRESS_MASK = 0x3FFF
        SWITCHABLE_WINDOW = 1

        RAM_START = 0xA000
        RAM_SIZE = 8 * KIBIBYTE

        # Where a write reaches each register.
        RAM_ENABLE_ADDRESSES = (0x0000..0x1FFF)
        ROM_BANK_ADDRESSES = (0x2000..0x3FFF)
        # In the low 4 bits of the register, it enables the RAM. Any other value disables it.
        RAM_ENABLE_CODE = 0x0A
        ROM_BANK_MASK = 0b1_1111

        # What the CPU reads when no RAM answers, often but not always (https://gbdev.io/pandocs/MBC1.html,
        # "A000-BFFF").
        NOTHING_ANSWERS = 0xFF

        def initialize(cartridge)
          @rom = cartridge.rom
          @rom_window_offsets = [0, ROM_BANK_SIZE]
          @has_ram = cartridge.header.type.features.include?(:ram)
          @ram = Array.new(RAM_SIZE, 0)
          @ram_enabled = false
        end

        def read_rom(address)
          window = address >> WINDOW_ADDRESS_WIDTH # glossary: block-number

          @rom[@rom_window_offsets[window] + (address & WINDOW_ADDRESS_MASK)] # glossary: low-bits
        end

        def write_rom(address, value)
          case address
          when RAM_ENABLE_ADDRESSES then enable_ram(value & Bits::LOW_NIBBLE_MASK) # glossary: low-nibble
          when ROM_BANK_ADDRESSES then choose_rom_bank(value & ROM_BANK_MASK) # glossary: low-bits
          end
        end

        def read_ram(address) = @ram_enabled ? @ram[address - RAM_START] : NOTHING_ANSWERS

        def write_ram(address, value)
          @ram[address - RAM_START] = value if @ram_enabled
        end

        private

        def enable_ram(code)
          @ram_enabled = @has_ram && code == RAM_ENABLE_CODE
        end

        # Bank 0 becomes 1, and then a number past the end of the ROM starts again from its first bank.
        def choose_rom_bank(number)
          number = 1 if number.zero?

          @rom_window_offsets[SWITCHABLE_WINDOW] = (number * ROM_BANK_SIZE) % @rom.size
        end
      end
    end
  end
end

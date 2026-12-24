# frozen_string_literal: true

module Ruby
  module Gbc
    module Mappers
      # The first mapper chip (https://gbdev.io/pandocs/MBC1.html). A game talks to it by writing to the addresses of
      # the ROM, where it has four registers. The first bank register chooses the bank at $4000-$7FFF. The second has 2
      # bits more, for a ROM or a RAM that needs them, and the mode says whether those also count at $0000-$3FFF and in
      # the RAM.
      class Mbc1
        include BankWindows

        # Where a write reaches each register.
        RAM_ENABLE_ADDRESSES = (0x0000..0x1FFF)
        FIRST_BANK_ADDRESSES = (0x2000..0x3FFF)
        SECOND_BANK_ADDRESSES = (0x4000..0x5FFF)
        # In the low 4 bits of the register, it enables the RAM. Any other value disables it.
        RAM_ENABLE_CODE = 0x0A
        FIRST_BANK_WIDTH = 5
        FIRST_BANK_MASK = 0b1_1111
        SECOND_BANK_MASK = 0b11
        # The mode is one bit: off is the simple mode, and on the advanced one.
        MODE_BIT = Bits::BIT_0

        # A collection of games, or multicart, does not connect the highest bit of the first bank register, so that
        # each game has 16 banks. The header does not tell it, but the second game starts at bank $10 with a header of
        # its own (https://gekkio.fi/files/gb-docs/gbctr.pdf, 14.4).
        MULTICART_FIRST_BANK_WIDTH = 4
        MULTICART_ROM_SIZE = 1024 * KIBIBYTE
        SECOND_GAME_LOGO_ADDRESS = (0x10 * ROM_BANK_SIZE) + Cartridge::Header::LOGO_ADDRESS
        LOGO = Cartridge::Header::LOGO_TOP_HALF.bytes.freeze

        def self.multicart?(rom)
          rom.size == MULTICART_ROM_SIZE && rom[SECOND_GAME_LOGO_ADDRESS, LOGO.size] == LOGO
        end

        def initialize(cartridge)
          connect_memories(cartridge)
          @first_bank_width = self.class.multicart?(@rom) ? MULTICART_FIRST_BANK_WIDTH : FIRST_BANK_WIDTH
          @first_bank = 0
          @second_bank = 0
          @advanced_mode = false
        end

        def write_rom(address, value)
          case address
          when RAM_ENABLE_ADDRESSES then write_ram_enable(value & Bits::LOW_NIBBLE_MASK) # glossary: low-nibble
          when FIRST_BANK_ADDRESSES then @first_bank = value & FIRST_BANK_MASK # glossary: low-bits
          when SECOND_BANK_ADDRESSES then @second_bank = value & SECOND_BANK_MASK # glossary: low-bits
          else @advanced_mode = value.anybits?(MODE_BIT)
          end

          show_banks
        end

        private

        def write_ram_enable(code)
          enable_ram(code == RAM_ENABLE_CODE)
        end

        def show_banks
          high_bits = @second_bank << @first_bank_width

          show_rom_bank(LOW_WINDOW, @advanced_mode ? high_bits : 0)
          show_rom_bank(HIGH_WINDOW, high_bits + low_bits)
          show_ram_bank(@advanced_mode ? @second_bank : 0)
        end

        # Bank 0 becomes 1. The rule looks at the whole register, even at the bit that a multicart does not connect.
        def low_bits
          return 1 if @first_bank.zero?

          @first_bank % (1 << @first_bank_width)
        end
      end
    end
  end
end

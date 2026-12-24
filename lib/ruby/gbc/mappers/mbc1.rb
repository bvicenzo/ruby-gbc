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
        FIRST_BANK_MASK = 0b1_1111
        SECOND_BANK_MASK = 0b11
        # How many banks the first bank register can count, so also the step of the second one.
        BANKS_OF_FIRST_REGISTER = 32
        # The mode is one bit: off is the simple mode, and on the advanced one.
        MODE_BIT = Bits::BIT_0

        # A collection of games, or multicart, does not connect the highest bit of the first bank register, so that
        # each game has 16 banks. The header does not tell it, but the second game starts at bank $10 with a header of
        # its own (https://gekkio.fi/files/gb-docs/gbctr.pdf, 14.4).
        MULTICART_BANKS_PER_GAME = 16
        MULTICART_ROM_SIZE = 1024 * KIBIBYTE
        SECOND_GAME_LOGO_ADDRESS = (MULTICART_BANKS_PER_GAME * ROM_BANK_SIZE) + Cartridge::Header::LOGO_ADDRESS
        LOGO = Cartridge::Header::LOGO_TOP_HALF.bytes.freeze

        def self.multicart?(rom)
          rom.size == MULTICART_ROM_SIZE && rom[SECOND_GAME_LOGO_ADDRESS, LOGO.size] == LOGO
        end

        def initialize(cartridge)
          connect_memories(cartridge)
          @second_bank_step = self.class.multicart?(@rom) ? MULTICART_BANKS_PER_GAME : BANKS_OF_FIRST_REGISTER
          @first_bank = 0
          @second_bank = 0
          @advanced_mode = false
        end

        def write_rom(address, value)
          case address
          when RAM_ENABLE_ADDRESSES then write_ram_switch(value & Bits::LOW_NIBBLE_MASK) # glossary: low-nibble
          when FIRST_BANK_ADDRESSES then @first_bank = value & FIRST_BANK_MASK # glossary: low-bits
          when SECOND_BANK_ADDRESSES then @second_bank = value & SECOND_BANK_MASK # glossary: low-bits
          else @advanced_mode = (value & MODE_BIT) != 0 # glossary: flag-set
          end

          show_banks
        end

        private

        def write_ram_switch(code)
          code == RAM_ENABLE_CODE ? enable_ram : disable_ram
        end

        def show_banks
          first_bank_in_reach = @second_bank * @second_bank_step

          show_rom_bank(LOW_WINDOW, @advanced_mode ? first_bank_in_reach : 0)
          show_rom_bank(HIGH_WINDOW, first_bank_in_reach + bank_within_reach)
          show_ram_bank(@advanced_mode ? @second_bank : 0)
        end

        # Bank 0 becomes 1. The rule looks at the whole register, even at the bit that a multicart does not connect.
        def bank_within_reach
          return 1 if @first_bank.zero?

          @first_bank % @second_bank_step
        end
      end
    end
  end
end

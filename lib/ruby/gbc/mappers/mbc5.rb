# frozen_string_literal: true

module Ruby
  module Gbc
    module Mappers
      # The mapper of most games of the Game Boy Color (https://gbdev.io/pandocs/MBC5.html). It is simpler than the ones
      # before: its registers hold the numbers of the banks, with no exception for the bank 0. That of the ROM has 9
      # bits, so it takes two registers.
      class Mbc5
        include BankWindows

        # Where a write reaches each register.
        RAM_ENABLE_ADDRESSES = (0x0000..0x1FFF)
        LOW_ROM_BANK_ADDRESSES = (0x2000..0x2FFF)
        HIGH_ROM_BANK_ADDRESSES = (0x3000..0x3FFF)
        RAM_BANK_ADDRESSES = (0x4000..0x5FFF)
        # It enables the RAM. Any other value disables it, even one that only ends in $A, which would do for the other
        # mappers (https://gekkio.fi/files/gb-docs/gbctr.pdf, 18.1; plans/17-mbc3-and-mbc5.md, decision 2).
        RAM_ENABLE_CODE = 0x0A
        HIGH_ROM_BANK_MASK = 0b1
        RAM_BANK_MASK = 0b1111
        # In a cartridge with a motor, the highest bit of the RAM bank drives it, and does not reach the RAM. We ignore
        # the motor (docs/architecture.md, Known gaps).
        RAM_BANK_MASK_WITH_MOTOR = 0b0111

        def initialize(cartridge)
          connect_memories(cartridge)
          @ram_bank_mask = cartridge.header.type.features.include?(:rumble) ? RAM_BANK_MASK_WITH_MOTOR : RAM_BANK_MASK
          @low_rom_bank = 1
          @high_rom_bank = 0
        end

        def write_rom(address, value)
          case address
          when RAM_ENABLE_ADDRESSES then value == RAM_ENABLE_CODE ? enable_ram : disable_ram
          when LOW_ROM_BANK_ADDRESSES then choose_rom_bank(low: value, high: @high_rom_bank)
          when HIGH_ROM_BANK_ADDRESSES
            choose_rom_bank(low: @low_rom_bank, high: value & HIGH_ROM_BANK_MASK) # glossary: low-bits
          when RAM_BANK_ADDRESSES then show_ram_bank(value & @ram_bank_mask) # glossary: low-bits
          end
        end

        private

        def choose_rom_bank(low:, high:)
          @low_rom_bank = low
          @high_rom_bank = high

          show_rom_bank(HIGH_WINDOW, (high << 8) | low) # glossary: combine-bytes
        end
      end
    end
  end
end

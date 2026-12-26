# frozen_string_literal: true

module Ruby
  module Gbc
    module BootRom
      # The boot ROM in front of the cartridge. While it is mapped, it stands in the place of the mapper in the bus: it
      # answers at its own addresses, and passes the others on. It also answers for the register BANK, with which it
      # unmaps itself (https://gekkio.fi/files/gb-docs/gbctr.pdf, 8 and 8.1). Then it leaves, so a game never goes through
      # here.
      class Overlay
        # The register BANK.
        BANK = 0xFF50
        ADDRESSES = [BANK].freeze

        UNMAP = Bits::BIT_0
        # The bits of BANK with no use read 1, and the other is 0 while the boot ROM is mapped.
        MAPPED = Bits::BYTE_MASK & ~UNMAP

        # That of the DMG ends where the header of the cartridge is. That of the Color goes on after it, and the header
        # stays visible in the middle (https://gbdev.io/pandocs/Power_Up_Sequence.html).
        FIRST_PART_END = 0x0100
        SECOND_PART_START = 0x0200

        # `boot_rom` is an Array of bytes, whose place is their address, and `mapper` is that of the cartridge. The block
        # is called when the boot ROM unmaps itself, and has to put the mapper back in its place.
        def initialize(boot_rom:, mapper:, &on_hand_over)
          @boot_rom = boot_rom
          @mapper = mapper
          @on_hand_over = on_hand_over
        end

        def read_rom(address) = covers?(address) ? @boot_rom[address] : @mapper.read_rom(address)

        # The cartridge does not even see a write to an address of the boot ROM.
        def write_rom(address, value)
          @mapper.write_rom(address, value) unless covers?(address)
        end

        def read_ram(address) = @mapper.read_ram(address)

        def write_ram(address, value)
          @mapper.write_ram(address, value)
        end

        def read(_address) = MAPPED

        def write(_address, value)
          @on_hand_over.call if value.anybits?(UNMAP)
        end

        private

        def covers?(address)
          address < FIRST_PART_END || (address >= SECOND_PART_START && address < @boot_rom.size)
        end
      end
    end
  end
end

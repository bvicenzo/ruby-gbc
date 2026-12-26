# frozen_string_literal: true

module Ruby
  module Gbc
    module Mappers
      # The memories of a cartridge too large for the addresses that the console gives it. They are cut into banks, and
      # the CPU sees them through windows: two for the ROM, at $0000-$3FFF and $4000-$7FFF, and one for the RAM, at
      # $A000-$BFFF. A mapper includes this module, and only says which bank is in each window when its registers
      # change (https://gbdev.io/pandocs/MBCs.html). Reads are on the hot path of every instruction, so a window is
      # kept as the place in memory where it starts.
      module BankWindows
        include BatteryRam

        ROM_BANK_SIZE = 16 * KIBIBYTE
        ROM_WINDOW_ADDRESS_WIDTH = 14
        ROM_WINDOW_ADDRESS_MASK = ROM_BANK_SIZE - 1
        # The windows of the ROM, at $0000-$3FFF and at $4000-$7FFF.
        LOW_WINDOW = 0
        HIGH_WINDOW = 1

        # A bank of RAM fills its window.
        RAM_BANK_SIZE = RAM_WINDOW_SIZE

        # A state of the console is kept without the ROM (`Console#snapshot`).
        attr_writer :rom

        def read_rom(address)
          window = address >> ROM_WINDOW_ADDRESS_WIDTH # glossary: block-number

          @rom[@rom_window_offsets[window] + (address & ROM_WINDOW_ADDRESS_MASK)] # glossary: low-bits
        end

        def read_ram(address)
          return NOTHING_ANSWERS unless @ram_enabled

          @ram[@ram_window_offset + (address & @ram_window_mask)] # glossary: low-bits
        end

        def write_ram(address, value)
          @ram[@ram_window_offset + (address & @ram_window_mask)] = value if @ram_enabled # glossary: low-bits
        end

        # Few cartridges have a clock, and those say it themselves.
        def real_time_clock = nil

        private

        # Puts the first banks in the windows, with the RAM disabled.
        def connect_memories(cartridge)
          @rom = cartridge.rom
          @rom_banks = @rom.size / ROM_BANK_SIZE
          @rom_window_offsets = [0, ROM_BANK_SIZE]
          connect_ram(cartridge.header)
        end

        # The type says whether there is RAM, and the size may contradict it (plans/08-mbc1.md, decision 3). A RAM
        # smaller than the window repeats in it, because it has no pins for the higher bits of the address
        # (decision 2).
        def connect_ram(header)
          @has_ram = header.type.features.include?(:ram)
          @has_battery = @has_ram && header.type.features.include?(:battery)
          @ram = Array.new(header.ram_size.zero? ? RAM_BANK_SIZE : header.ram_size, 0)
          @ram_window_mask = [@ram.size, RAM_BANK_SIZE].min - 1
          @ram_window_offset = 0
          @ram_enabled = false
        end

        # A number past the last bank starts again from the first, because the ROM has no pins for the higher bits of
        # the number (https://gbdev.io/pandocs/MBC1.html#20003fff--rom-bank-number-write-only). It is the size of the
        # ROM that counts, not the one that the header declares.
        def show_rom_bank(window, number)
          @rom_window_offsets[window] = (number % @rom_banks) * ROM_BANK_SIZE
        end

        def show_ram_bank(number)
          @ram_window_offset = (number * RAM_BANK_SIZE) % @ram.size
        end

        def enable_ram
          @ram_enabled = @has_ram
        end

        def disable_ram
          @ram_enabled = false
        end
      end
    end
  end
end

# frozen_string_literal: true

module Ruby
  module Gbc
    module Mappers
      # The mapper of Pokémon Red and Pokémon Crystal, among others (https://gbdev.io/pandocs/MBC3.html). It may have a
      # clock, whose registers take the place of the RAM in its window when a game chooses one of them.
      class Mbc3
        include BankWindows

        # Where a write reaches each register. The last one, for the addresses that are left, latches the clock.
        RAM_ENABLE_ADDRESSES = (0x0000..0x1FFF)
        ROM_BANK_ADDRESSES = (0x2000..0x3FFF)
        RAM_SELECTION_ADDRESSES = (0x4000..0x5FFF)
        # In the low 4 bits of the register, it enables the RAM and the clock. Any other value disables them.
        RAM_ENABLE_CODE = 0x0A
        ROM_BANK_MASK = 0b0111_1111
        # The number has 4 bits (https://github.com/LIJI32/SameBoy/blob/master/Core/gb.h, mbc3).
        SELECTION_MASK = Bits::LOW_NIBBLE_MASK
        # The numbers that choose a register of the clock, and not a bank of the RAM.
        CLOCK_SELECTIONS = (0x08..0x0C)

        # What the chip reaches: 128 banks of ROM and 4 of RAM. A variant, the MBC30, reaches twice as many of both, so
        # its ROM bank has 8 bits. The header does not tell it, but no other chip of this family reaches memories larger
        # than these (https://gbdev.io/pandocs/MBC3.html#mbc30).
        LARGEST_ROM = 128 * ROM_BANK_SIZE
        RAM_BANKS = 4
        LARGEST_RAM = RAM_BANKS * RAM_BANK_SIZE
        RAM_BANKS_OF_MBC30 = 8

        # The clock, or nil when the cartridge has none.
        attr_reader :real_time_clock

        def initialize(cartridge)
          connect_memories(cartridge)
          mbc30 = @rom.size > LARGEST_ROM || @ram.size > LARGEST_RAM
          @rom_bank_mask = mbc30 ? Bits::BYTE_MASK : ROM_BANK_MASK
          @ram_banks_reached = mbc30 ? RAM_BANKS_OF_MBC30 : RAM_BANKS
          @real_time_clock = RealTimeClock.new if cartridge.header.type.features.include?(:clock)
          @enabled = false
          @selection = 0
          @clock_answers = false
          @clock_register = 0
        end

        def write_rom(address, value)
          case address
          when RAM_ENABLE_ADDRESSES
            choose_ram(@selection, enabled: (value & Bits::LOW_NIBBLE_MASK) == RAM_ENABLE_CODE) # glossary: low-nibble
          when ROM_BANK_ADDRESSES then choose_rom_bank(value & @rom_bank_mask) # glossary: low-bits
          when RAM_SELECTION_ADDRESSES then choose_ram(value & SELECTION_MASK, enabled: @enabled) # glossary: low-nibble
          else @real_time_clock&.latch(value)
          end
        end

        def read_ram(address)
          @clock_answers ? @real_time_clock.read(@clock_register) : super
        end

        def write_ram(address, value)
          @clock_answers ? @real_time_clock.write(@clock_register, value) : super
        end

        # A battery may keep the clock and nothing else. Then there is a save, with no RAM in it.
        def battery_ram = clock_alone? ? [] : super

        def battery_ram=(bytes)
          super unless clock_alone?
        end

        private

        def clock_alone? = @real_time_clock && !@has_ram

        # Bank 0 becomes 1.
        def choose_rom_bank(number)
          show_rom_bank(HIGH_WINDOW, number.zero? ? 1 : number)
        end

        # Chooses what answers at $A000-$BFFF: a bank of the RAM, a register of the clock, or nothing.
        def choose_ram(selection, enabled:)
          @selection = selection
          @enabled = enabled
          @clock_answers = enabled && !@real_time_clock.nil? && CLOCK_SELECTIONS.cover?(selection)
          @clock_register = selection - CLOCK_SELECTIONS.begin if @clock_answers

          show_ram_bank(selection)
          enabled && ram_bank?(selection) ? enable_ram : disable_ram
        end

        # With a clock, the numbers past the last bank that the chip reaches do not choose the RAM. With none, they start
        # again from the first bank (https://github.com/LIJI32/SameBoy/blob/master/Core/memory.c, read_mbc_ram).
        def ram_bank?(selection)
          !@real_time_clock || selection < @ram_banks_reached
        end
      end
    end
  end
end

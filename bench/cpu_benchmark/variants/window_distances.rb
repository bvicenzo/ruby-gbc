# frozen_string_literal: true

# The tables of windows of work RAM and of the ROM with, for each window, how far an address in it is from its place in
# the memory, and not where the window starts. Adding the address is then all that is left to do.
module Ruby
  module Gbc
    class Bus
      # By the 4 high bits of the address: $C000, $D000, and their echo at $E000 and $F000.
      WORK_RAM_DISTANCES = Array.new(16, 0).fill(-0xC000, 0xC, 2).fill(-0xE000, 0xE, 2).freeze

      private

      def read_work_ram(address) = @work_ram[@work_ram_window_offsets[address >> WINDOW_ADDRESS_WIDTH] + address]

      def write_work_ram(address, value)
        @work_ram[@work_ram_window_offsets[address >> WINDOW_ADDRESS_WIDTH] + address] = value
      end
    end

    module Mappers
      module BankWindows
        def read_rom(address) = @rom[@rom_window_offsets[address >> ROM_WINDOW_ADDRESS_WIDTH] + address]

        private

        def show_rom_bank(window, number)
          @rom_window_offsets[window] = ((number % @rom_banks) - window) * ROM_BANK_SIZE
        end
      end
    end
  end
end

CpuBenchmark::SourceRewrite.load(
  'bus.rb',
  {
    'WORK_RAM_WINDOW_OFFSETS.dup' => 'WORK_RAM_DISTANCES.dup',
    /^      def (read|write)_work_ram\(.*?^      end\n/m => ''
  }
)
CpuBenchmark::SourceRewrite.load(
  'mappers/bank_windows.rb',
  {
    '@rom_window_offsets = [0, ROM_BANK_SIZE]' => '@rom_window_offsets = [0, 0]',
    /^        def (read_rom|show_rom_bank)\(.*?^        end\n/m => ''
  }
)

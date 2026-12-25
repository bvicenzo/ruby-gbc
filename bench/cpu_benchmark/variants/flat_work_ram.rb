# frozen_string_literal: true

# Work RAM with no table of windows. Only the Color changes its banks, so on the first model the table always says the
# same. The originals are taken out, so that the variant fails if they get other names.
CpuBenchmark::SourceRewrite.load('bus.rb', { /^      def (read|write)_work_ram\(.*?^      end\n/m => '' })

module Ruby
  module Gbc
    class Bus
      WORK_RAM_ADDRESS_MASK = (FEWEST_WORK_RAM_BANKS * WORK_RAM_BANK_SIZE) - 1

      private

      def read_work_ram(address) = @work_ram[address & WORK_RAM_ADDRESS_MASK]

      def write_work_ram(address, value)
        @work_ram[address & WORK_RAM_ADDRESS_MASK] = value
      end
    end
  end
end

# frozen_string_literal: true

# Work RAM with no table of windows. Only the Color changes its banks, so on the first model the table always says the
# same.
module Ruby
  module Gbc
    class Bus
      WORK_RAM_ADDRESS_MASK = WORK_RAM_SIZE - 1

      private

      def read_work_ram(address) = @work_ram[address & WORK_RAM_ADDRESS_MASK]

      def write_work_ram(address, value)
        @work_ram[address & WORK_RAM_ADDRESS_MASK] = value
      end
    end
  end
end

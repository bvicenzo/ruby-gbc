# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # WBK, which chooses the bank of work RAM at $D000-$DFFF
      # (https://gbdev.io/pandocs/CGB_Registers.html#ff70--wbksvbk-cgb-mode-only-wram-bank).
      class WorkRamBankRegister < Register
        def initialize(bus:)
          super(writable: WORK_RAM_BANK_BITS)
          @bus = bus
        end

        def write(_address, value)
          super
          @bus.select_work_ram_bank(@value)
        end
      end
    end
  end
end

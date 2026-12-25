# frozen_string_literal: true

module Ruby
  module Gbc
    module Mappers
      # The RAM of a cartridge seen from outside the console, so that it can be kept in a file. In the cartridge a battery
      # keeps it (https://gbdev.io/pandocs/The_Cartridge_Header.html#0147--cartridge-type). A mapper includes this module,
      # and has its RAM in `@ram` and whether a battery keeps it in `@has_battery`.
      module BatteryRam
        # A copy of all the RAM, one bank after the other, or nil when no battery keeps it. Whether the game has the RAM
        # enabled does not matter: that closes the door to it, and does not empty it.
        def battery_ram
          @ram.dup if @has_battery
        end

        # Puts back what was kept. Raises ArgumentError when it is not as large as the RAM.
        def battery_ram=(bytes)
          raise ArgumentError, "the RAM has #{@ram.size} bytes, and not #{bytes.size}" if bytes.size != @ram.size

          @ram.replace(bytes)
        end
      end
    end
  end
end

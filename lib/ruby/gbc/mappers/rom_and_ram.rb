# frozen_string_literal: true

module Ruby
  module Gbc
    module Mappers
      # A cartridge with no mapper and with RAM, whose exact behaviour Pan Docs calls unknown
      # (https://gbdev.io/pandocs/The_Cartridge_Header.html#0147--cartridge-type). We fill the whole window at
      # $A000-$BFFF, the most that can be connected (https://gbdev.io/pandocs/nombc.html), whatever size the header
      # declares.
      class RomAndRam < RomOnly
        include BatteryRam

        RAM_START = 0xA000

        def initialize(cartridge)
          super
          @ram = Array.new(RAM_WINDOW_SIZE, 0)
          @has_battery = cartridge.header.type.features.include?(:battery)
        end

        def read_ram(address) = @ram[address - RAM_START]

        def write_ram(address, value)
          @ram[address - RAM_START] = value
        end
      end
    end
  end
end

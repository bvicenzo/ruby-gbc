# frozen_string_literal: true

module Ruby
  module Gbc
    module Mappers
      # A cartridge with no mapper and no RAM: its ROM is directly at $0000-$7FFF
      # (https://gbdev.io/pandocs/nombc.html). Writes reach no chip, so they do nothing.
      class RomOnly
        # A state of the console is kept without the ROM (`Console#snapshot`).
        attr_writer :rom

        def initialize(cartridge)
          @rom = cartridge.rom
        end

        def read_rom(address) = @rom[address]

        def write_rom(_address, _value) = nil

        def read_ram(_address) = NOTHING_ANSWERS

        def write_ram(_address, _value) = nil

        # There is nothing for a battery to keep.
        def battery_ram = nil
        def real_time_clock = nil
      end
    end
  end
end

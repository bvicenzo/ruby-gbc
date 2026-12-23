# frozen_string_literal: true

module Ruby
  module Gbc
    module Mappers
      # A cartridge with no mapper and no RAM: its ROM is directly at $0000-$7FFF
      # (https://gbdev.io/pandocs/nombc.html). Writes reach no chip, so they do nothing.
      class RomOnly
        # What the CPU reads when nothing answers: resistors pull the lines of the cartridge to 1. Bits that were 0 just
        # before may still be read as 0, which we do not model (https://gekkio.fi/files/gb-docs/gbctr.pdf, 3.1 and
        # 13.1).
        NOTHING_ANSWERS = 0xFF

        def initialize(cartridge)
          @rom = cartridge.rom
        end

        def read_rom(address) = @rom[address]

        def write_rom(_address, _value) = nil

        def read_ram(_address) = NOTHING_ANSWERS

        def write_ram(_address, _value) = nil
      end
    end
  end
end

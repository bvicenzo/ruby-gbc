# frozen_string_literal: true

module Ruby
  module Gbc
    # What the console finds in the cartridge slot: one class per way of wiring the cartridge's memories. Each answers
    # `read_rom`, `write_rom`, `read_ram` and `write_ram`, always with the address that the CPU used.
    module Mappers
    end
  end
end

require_relative 'mappers/rom_only'
require_relative 'mappers/rom_and_ram'

# frozen_string_literal: true

module Ruby
  module Gbc
    # What the console finds in the cartridge slot: one class per way of wiring the cartridge's memories. Each answers
    # `read_rom`, `write_rom`, `read_ram` and `write_ram`, always with the address that the CPU used.
    module Mappers
      # The header names a mapper that has no class here yet.
      class Unsupported < Gbc::Error; end

      # The mapper for a cartridge. Raises Unsupported when we do not have it yet.
      def self.build(cartridge)
        type = cartridge.header.type
        raise Unsupported, "cartridges of type #{type.name} are not supported yet" unless type.mapper == :rom_only

        type.features.include?(:ram) ? RomAndRam.new(cartridge) : RomOnly.new(cartridge)
      end
    end
  end
end

require_relative 'mappers/rom_only'
require_relative 'mappers/rom_and_ram'

# frozen_string_literal: true

module Ruby
  module Gbc
    # What the console finds in the cartridge slot: one class per way of wiring the cartridge's memories. Each answers
    # `read_rom`, `write_rom`, `read_ram` and `write_ram`, always with the address that the CPU used, `battery_ram`,
    # and `real_time_clock`, which is nil when the cartridge has no clock.
    module Mappers
      # The header names a mapper that has no class here yet.
      class Unsupported < Gbc::Error; end

      # What the CPU reads when nothing answers: resistors pull the lines of the cartridge to 1. Bits that were 0 just
      # before may still be read as 0, which we do not model (https://gekkio.fi/files/gb-docs/gbctr.pdf, 3.1 and 13.1).
      NOTHING_ANSWERS = 0xFF
      # The addresses for the RAM of a cartridge, $A000-$BFFF (https://gbdev.io/pandocs/Memory_Map.html).
      RAM_WINDOW_SIZE = 8 * KIBIBYTE

      # The mapper for a cartridge. Raises Unsupported when we do not have it yet.
      def self.build(cartridge)
        type = cartridge.header.type

        case type.mapper
        when :rom_only then type.features.include?(:ram) ? RomAndRam.new(cartridge) : RomOnly.new(cartridge)
        when :mbc1 then Mbc1.new(cartridge)
        when :mbc3 then Mbc3.new(cartridge)
        when :mbc5 then Mbc5.new(cartridge)
        else raise Unsupported, "cartridges of type #{type.name} are not supported yet"
        end
      end
    end
  end
end

require_relative 'mappers/battery_ram'
require_relative 'mappers/rom_only'
require_relative 'mappers/rom_and_ram'
require_relative 'mappers/bank_windows'
require_relative 'mappers/mbc1'
require_relative 'mappers/real_time_clock'
require_relative 'mappers/mbc3'
require_relative 'mappers/mbc5'

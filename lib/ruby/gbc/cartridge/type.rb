# frozen_string_literal: true

module Ruby
  module Gbc
    class Cartridge
      Type = Data.define(:mapper, :features)

      # The hardware inside the cartridge: its mapper, and the features that come with it, in the order of the table
      # (https://gbdev.io/pandocs/The_Cartridge_Header.html#0147--cartridge-type). A feature is `:ram`, `:battery`,
      # `:clock` (TIMER in the table), `:rumble` or `:sensor`. A mapper in the table may still have no class here.
      class Type
        # The features are frozen because every cartridge of the type shares them.
        def initialize(mapper:, features:) = super(mapper:, features: features.dup.freeze)

        BY_CODE = {
          0x00 => new(mapper: :rom_only, features: []),
          0x01 => new(mapper: :mbc1, features: []),
          0x02 => new(mapper: :mbc1, features: [:ram]),
          0x03 => new(mapper: :mbc1, features: %i[ram battery]),
          0x05 => new(mapper: :mbc2, features: []),
          0x06 => new(mapper: :mbc2, features: [:battery]),
          0x08 => new(mapper: :rom_only, features: [:ram]),
          0x09 => new(mapper: :rom_only, features: %i[ram battery]),
          0x0B => new(mapper: :mmm01, features: []),
          0x0C => new(mapper: :mmm01, features: [:ram]),
          0x0D => new(mapper: :mmm01, features: %i[ram battery]),
          0x0F => new(mapper: :mbc3, features: %i[clock battery]),
          0x10 => new(mapper: :mbc3, features: %i[clock ram battery]),
          0x11 => new(mapper: :mbc3, features: []),
          0x12 => new(mapper: :mbc3, features: [:ram]),
          0x13 => new(mapper: :mbc3, features: %i[ram battery]),
          0x19 => new(mapper: :mbc5, features: []),
          0x1A => new(mapper: :mbc5, features: [:ram]),
          0x1B => new(mapper: :mbc5, features: %i[ram battery]),
          0x1C => new(mapper: :mbc5, features: [:rumble]),
          0x1D => new(mapper: :mbc5, features: %i[rumble ram]),
          0x1E => new(mapper: :mbc5, features: %i[rumble ram battery]),
          0x20 => new(mapper: :mbc6, features: []),
          0x22 => new(mapper: :mbc7, features: %i[sensor rumble ram battery]),
          0xFC => new(mapper: :pocket_camera, features: []),
          0xFD => new(mapper: :tama5, features: []),
          0xFE => new(mapper: :huc3, features: []),
          0xFF => new(mapper: :huc1, features: %i[ram battery])
        }.freeze

        # The type for the byte at $0147. Raises UnsupportedHeader when the table does not list it.
        def self.from_code(code)
          BY_CODE.fetch(code) { raise UnsupportedHeader, format('unknown cartridge type $%02X', code) }
        end

        # As the table writes it, but for spaces, and for its TIMER, which is CLOCK here: MBC3 + CLOCK + RAM + BATTERY.
        def name
          memory_chip = mapper == :rom_only && features.any? ? :rom : mapper

          [memory_chip, *features].join(' + ').upcase.tr('_', ' ')
        end
      end
    end
  end
end

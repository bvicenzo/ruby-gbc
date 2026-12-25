# frozen_string_literal: true

module Ruby
  module Gbc
    # Chooses the console that plays a cartridge. The modules that it gives answer the same names, and are what
    # `Console` takes as its `model` (docs/architecture.md, Models).
    module Models
      DMG = 'dmg'
      CGB = 'cgb'
      NAMES = [DMG, CGB].freeze

      # `name` is one of `NAMES`. With none, the console that the game was made for: the Color if its header says that
      # it uses one. The Color takes any game, and plays in Non-CGB Mode those that do not know it
      # (https://gbdev.io/pandocs/The_Cartridge_Header.html#0143--cgb-flag).
      def self.choose(header, name = nil)
        knows_the_color = header.cgb_support != :none

        name ||= knows_the_color ? CGB : DMG
        return Dmg if name == DMG

        knows_the_color ? Cgb : Cgb::NonCgbMode
      end
    end
  end
end

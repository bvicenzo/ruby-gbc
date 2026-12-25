# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      CompatibilityPalettes = Data.define(:first_objects, :second_objects, :background)

      # The colours that the boot ROM of the Color gives to a game of the original, which has only shades: 4 for the
      # background, and 4 for each of the two palettes of the objects
      # (https://gbdev.io/pandocs/Power_Up_Sequence.html#compatibility-palettes).
      class CompatibilityPalettes
        # For the games that the boot ROM does not know.
        DEFAULT_SET = 0
        FOURTH_LETTER = 3

        # Those that who plays can choose, by holding these buttons when the console is turned on.
        def self.names = Tables::BY_BUTTONS.keys

        # `name` is one of `names`.
        def self.named(name) = of_set(Tables::BY_BUTTONS.fetch(name))

        # Those that the boot ROM chooses for a game. It knows only games of Nintendo, by their titles.
        def self.for(header)
          return of_set(DEFAULT_SET) unless header.by_nintendo?

          checksum = header.title_checksum
          by_letter = Tables::BY_CHECKSUM_AND_LETTER.fetch(checksum, {})
          fourth_letter = header.title_bytes[FOURTH_LETTER]

          of_set(Tables::BY_CHECKSUM[checksum] || by_letter.fetch(fourth_letter, DEFAULT_SET))
        end

        def self.of_set(number) = new(*Tables::SETS[number].map { |row| Tables::ROWS[row] })
        private_class_method :of_set
      end
    end
  end
end

require_relative 'compatibility_palettes/tables'

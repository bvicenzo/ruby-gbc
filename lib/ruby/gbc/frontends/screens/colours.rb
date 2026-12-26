# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Screens
        # The colours of the menus, 15 bits each, as those of a game (docs/architecture.md, Frame buffer contract).
        module Colours
          # The levels go from 0 to 31.
          def self.mix(red, green, blue) = red | (green << 5) | (blue << 10)

          BACKGROUND = mix(3, 3, 6)
          TEXT = mix(31, 31, 31)
          QUIET = mix(18, 18, 21)
          HIGHLIGHT = mix(31, 27, 8)
          WARNING = mix(31, 14, 11)
        end
      end
    end
  end
end

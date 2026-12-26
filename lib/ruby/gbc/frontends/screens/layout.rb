# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Screens
        # Where the picture of a game is in a menu that has one beside a list, at half its size, in pixels.
        module Layout
          PICTURE = { left: 8, top: 4 }.freeze
          PICTURE_AREA = { **PICTURE, width: Canvas::WIDTH / 2, height: Canvas::HEIGHT / 2 }.freeze
          # The first column on the right of it.
          DETAILS_COLUMN = 12
        end
      end
    end
  end
end

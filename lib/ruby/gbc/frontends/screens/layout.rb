# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Screens
        # Where things are in a menu that has the picture of a game: that picture in the middle, what it is below, and
        # then a list.
        module Layout
          # In pixels.
          PICTURE = { left: 80, top: 8 }.freeze
          PICTURE_AREA = { **PICTURE, width: Ppu::Picture::WIDTH, height: Ppu::Picture::HEIGHT }.freeze
          # The cells inside the picture.
          PICTURE_COLUMNS = (10...30)
          PICTURE_ROWS = (1...19)
          CAPTION_ROW = 20
          LIST_ROW = 23
          LIST_ROWS = 10
          CURSOR_COLUMN = 2
          NAME_COLUMN = 3
          SAVE_COLUMN = 36
          STATE_COLUMN = 37
          # Of what says that the list goes on.
          ARROW_COLUMN = 38
        end
      end
    end
  end
end

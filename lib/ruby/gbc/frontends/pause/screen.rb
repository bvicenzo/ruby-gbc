# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Pause
        # What the menu looks like: a box in the middle of the darkened picture. And the choice of a slot: the picture
        # of the slot in focus, and the slots below it.
        class Screen
          include Screens
          include Screens::Layout

          BOX_COLUMNS = 16
          BOX_COLUMN = (Canvas::COLUMNS - BOX_COLUMNS) / 2
          # Besides the entries: the title, a row without text below it, and one more at each end.
          OTHER_BOX_ROWS = 4
          # Inside the box.
          MENU_TITLE_ROW = 1
          FIRST_ENTRY_ROW = 3

          SLOT = 'SLOT '
          EMPTY = 'EMPTY'
          # For a state that this version, or this console, cannot use.
          NO_PICTURE = 'NO PICTURE'
          NOTE_ROW = 9

          def initialize
            @canvas = Canvas.new
          end

          # `background` is a picture as large as a Canvas, and `labels` has the text of each entry of the `choices`.
          # The picture is always the same Array.
          def menu(background:, title:, choices:, labels:)
            @canvas.copy(background)
            top_row = draw_box(choices.entries.size + OTHER_BOX_ROWS)
            @canvas.write_centred(title, row: top_row + MENU_TITLE_ROW, colour: Colours::HIGHLIGHT)
            choices.entries.each.with_index(top_row + FIRST_ENTRY_ROW) do |entry, row|
              write_entry(labels.fetch(entry), entry, choices:, column: BOX_COLUMN + 1, row:)
            end
            @canvas.frame_buffer
          end

          # The `written` slots have a mark. `picture` is that of the slot in focus, or nil when it has none.
          def slots(title:, choices:, written:, picture:)
            @canvas.clear
            draw_picture(picture, written: written.include?(choices.focus))
            @canvas.write_centred(title, row: CAPTION_ROW, colour: Colours::HIGHLIGHT)
            choices.entries.each.with_index(LIST_ROW) do |slot, row|
              write_entry("#{SLOT}#{slot}", slot, choices:, column: CURSOR_COLUMN, row:)
              next unless written.include?(slot)

              @canvas.write(PixelFont::STATE_MARK, column: STATE_COLUMN, row:, colour: Colours::HIGHLIGHT)
            end
            @canvas.frame_buffer
          end

          private

          # Gives its first row.
          def draw_box(rows)
            top_row = (Canvas::ROWS - rows) / 2
            area = {
              left: BOX_COLUMN * Canvas::CELL_SIZE,
              top: top_row * Canvas::CELL_SIZE,
              width: BOX_COLUMNS * Canvas::CELL_SIZE,
              height: rows * Canvas::CELL_SIZE
            }
            @canvas.fill(**area, colour: Colours::BACKGROUND)
            @canvas.surround(**area, colour: Colours::QUIET)
            top_row
          end

          def draw_picture(picture, written:)
            @canvas.surround(**PICTURE_AREA, colour: Colours::QUIET)

            if picture
              @canvas.draw(picture, **PICTURE)
            elsif written
              @canvas.write_centred(NO_PICTURE, row: NOTE_ROW, colour: Colours::WARNING)
            else
              @canvas.write_centred(EMPTY, row: NOTE_ROW, colour: Colours::QUIET)
            end
          end

          def write_entry(text, entry, choices:, column:, row:)
            colour = choices.colour_of(entry)

            @canvas.write(PixelFont::CURSOR, column:, row:, colour:) if entry == choices.focus
            @canvas.write(text, column: column + 1, row:, colour:)
          end
        end
      end
    end
  end
end

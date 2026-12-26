# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Pause
        # What the menu looks like: a box in the middle of the darkened picture. And the choice of a slot: the picture of
        # the slot in focus on the left, and the slots on the right.
        class Screen
          include Screens
          include Screens::Layout

          BOX_COLUMN = 2
          BOX_COLUMNS = 16
          # Besides the entries: the title, a row without text below it, and one more at each end.
          OTHER_BOX_ROWS = 4
          FIRST_ENTRY_ROW = 3

          SLOT_ROW = 1
          SLOT = 'SLOT '
          MARK_COLUMN = 19
          TITLE_ROW = 12
          EMPTY = 'EMPTY'
          EMPTY_COLUMN = 4
          EMPTY_ROW = 4

          def initialize
            @canvas = Canvas.new
          end

          # `labels` has the text of each entry of the `choices`. The picture is always the same Array.
          def menu(background:, title:, choices:, labels:)
            @canvas.copy(background)
            top_row = draw_box(choices.entries.size + OTHER_BOX_ROWS)
            @canvas.write(title, column: BOX_COLUMN + 2, row: top_row + 1, colour: Colours::HIGHLIGHT)
            choices.entries.each.with_index(top_row + FIRST_ENTRY_ROW) do |entry, row|
              write_entry(labels.fetch(entry), entry, choices:, column: BOX_COLUMN + 1, row:)
            end
            @canvas.frame_buffer
          end

          # The `written` slots have a mark. `picture` is that of the slot in focus, or nil when it is empty.
          def slots(title:, choices:, written:, picture:)
            @canvas.clear
            draw_picture(picture)
            @canvas.write(title, column: 1, row: TITLE_ROW, colour: Colours::HIGHLIGHT)
            choices.entries.each.with_index(SLOT_ROW) do |slot, row|
              write_entry("#{SLOT}#{slot}", slot, choices:, column: DETAILS_COLUMN, row:)
              next unless written.include?(slot)

              @canvas.write(PixelFont::STATE_MARK, column: MARK_COLUMN, row:, colour: Colours::HIGHLIGHT)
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

          def draw_picture(picture)
            @canvas.surround(**PICTURE_AREA, colour: Colours::QUIET)
            return @canvas.draw_half(picture, **PICTURE) if picture

            @canvas.write(EMPTY, column: EMPTY_COLUMN, row: EMPTY_ROW, colour: Colours::QUIET)
          end

          def write_entry(text, entry, choices:, column:, row:)
            in_focus = entry == choices.focus
            colour = in_focus ? Colours::HIGHLIGHT : Colours::TEXT
            colour = Colours::QUIET unless choices.available?(entry)

            @canvas.write(PixelFont::CURSOR, column:, row:, colour:) if in_focus
            @canvas.write(text, column: column + 1, row:, colour:)
          end
        end
      end
    end
  end
end

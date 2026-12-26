# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Settings
        # What the settings and the controls look like: a title, a row for each entry with its value on the right, and
        # what there is to say below.
        class Screen
          include Screens

          TITLE_ROW = 0
          SUBTITLE_ROW = 2
          FIRST_ENTRY_ROW = 4
          ENTRY_ROWS = 9
          FIRST_NOTE_ROW = 14
          NOTE_ROWS = 2
          HINT_ROW = 17
          LABEL_COLUMN = 1
          VALUE_COLUMN = 12
          VALUE_COLUMNS = 7
          # Of the arrows that say that there are more entries.
          ARROW_COLUMN = 19

          def initialize
            @canvas = Canvas.new
          end

          # There are one or two `titles`. `rows` has the label and the value of each entry of the `choices`. The `notes` that do not fit are left out.
          # The picture is always the same Array.
          def draw(titles:, choices:, rows:, notes:, hint:)
            @canvas.clear
            title, subtitle = titles
            @canvas.write(title, column: LABEL_COLUMN, row: TITLE_ROW, colour: Colours::HIGHLIGHT)
            @canvas.write(subtitle, column: 0, row: SUBTITLE_ROW) if subtitle
            write_entries(choices, rows)
            notes.first(NOTE_ROWS).each.with_index(FIRST_NOTE_ROW) { |note, row| @canvas.write(note, column: 0, row:) }
            @canvas.write(hint, column: 0, row: HINT_ROW, colour: Colours::QUIET)
            @canvas.frame_buffer
          end

          private

          def write_entries(choices, rows)
            choices.seen.each.with_index(FIRST_ENTRY_ROW) { |entry, row| write_entry(entry, choices, rows, row) }
            @canvas.write(PixelFont::MORE_ABOVE, column: ARROW_COLUMN, row: FIRST_ENTRY_ROW) if choices.more_above?
            return unless choices.more_below?

            @canvas.write(PixelFont::MORE_BELOW, column: ARROW_COLUMN, row: FIRST_ENTRY_ROW + ENTRY_ROWS - 1)
          end

          def write_entry(entry, choices, rows, row)
            label, value = rows.fetch(entry)
            colour = choices.colour_of(entry)

            @canvas.write(PixelFont::CURSOR, column: 0, row:, colour:) if entry == choices.focus
            @canvas.write(label, column: LABEL_COLUMN, row:, colour:)
            @canvas.write(value[0, VALUE_COLUMNS], column: VALUE_COLUMN, row:, colour:)
          end
        end
      end
    end
  end
end

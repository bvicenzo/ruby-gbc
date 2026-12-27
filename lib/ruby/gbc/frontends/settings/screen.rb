# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Settings
        # What the settings and the controls look like: a title, a row for each entry with its value on the right, and
        # what there is to say below.
        class Screen
          include Screens

          TITLE_ROW = 2
          SUBTITLE_ROW = 4
          FIRST_ENTRY_ROW = 6
          FIRST_NOTE_ROW = 29
          NOTE_ROWS = 2
          HINT_ROW = 33
          CURSOR_COLUMN = 2
          LABEL_COLUMN = 3
          VALUE_COLUMN = 18
          VALUE_COLUMNS = 20

          def initialize
            @canvas = Canvas.new
          end

          # There are one or two `titles`. `rows` has the label and the value of each entry of the `choices`. The
          # `notes` that do not fit are left out. The picture is always the same Array.
          def draw(titles:, choices:, rows:, notes:, hint:)
            @canvas.clear
            title, subtitle = titles
            @canvas.write_centred(title, row: TITLE_ROW, colour: Colours::HIGHLIGHT)
            @canvas.write_centred(subtitle, row: SUBTITLE_ROW) if subtitle
            choices.entries.each.with_index(FIRST_ENTRY_ROW) { |entry, row| write_entry(entry, choices, rows, row) }
            notes.first(NOTE_ROWS).each.with_index(FIRST_NOTE_ROW) { |note, row| @canvas.write_centred(note, row:) }
            @canvas.write_centred(hint, row: HINT_ROW, colour: Colours::QUIET)
            @canvas.frame_buffer
          end

          private

          def write_entry(entry, choices, rows, row)
            label, value = rows.fetch(entry)
            colour = choices.colour_of(entry)

            @canvas.write(PixelFont::CURSOR, column: CURSOR_COLUMN, row:, colour:) if entry == choices.focus
            @canvas.write(label, column: LABEL_COLUMN, row:, colour:)
            @canvas.write(value[0, VALUE_COLUMNS], column: VALUE_COLUMN, row:, colour:)
          end
        end
      end
    end
  end
end

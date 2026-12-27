# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Browser
        # What the list looks like: the picture of the game in focus, with what there is to know about it below, and
        # then the names, each with the marks of its save and its states.
        class Screen
          include Screens
          include Screens::Layout

          MODEL_ROW = CAPTION_ROW + 1
          NAME_COLUMNS = SAVE_COLUMN - NAME_COLUMN - 1
          # In the place of what is left out of a long name.
          CUT = '..'
          MODELS = { none: 'FOR THE ORIGINAL', optional: 'FOR BOTH CONSOLES', required: 'FOR THE COLOR' }.freeze

          NO_GAMES = 'NO GAMES IN'
          NO_GAMES_ROW = 15
          FOLDER_ROW = 17
          FOLDER_COLUMNS = Canvas::COLUMNS - 2

          def initialize
            @canvas = Canvas.new
          end

          # `preview` is a picture of the console, or nil when there is none, and `problem` why there is none, or nil.
          # The picture that it gives is always the same Array.
          def list(roms:, cursor:, preview:, problem:)
            @canvas.clear
            draw_picture(preview, problem)
            write_caption(roms.fetch(cursor.focus))
            cursor.seen.each.with_index(LIST_ROW) do |place, row|
              write_rom(roms.fetch(place), row, in_focus: place == cursor.focus)
            end
            write_arrows(cursor)
            @canvas.frame_buffer
          end

          # For a folder with no games. The end of a long path says more than its start.
          def empty(folder)
            path = PixelFont.printable(folder)

            @canvas.clear
            @canvas.write_centred(NO_GAMES, row: NO_GAMES_ROW)
            @canvas.write_centred(path[-FOLDER_COLUMNS..] || path, row: FOLDER_ROW, colour: Colours::HIGHLIGHT)
            @canvas.frame_buffer
          end

          private

          def draw_picture(preview, problem)
            @canvas.surround(**PICTURE_AREA, colour: Colours::QUIET)
            @canvas.draw(preview, **PICTURE) if preview
            write_problem(problem) if problem
          end

          def write_problem(problem)
            rows = TextRows
              .of(PixelFont.printable(problem), columns: PICTURE_COLUMNS)
              .first(PICTURE_ROWS)
            first_row = FIRST_PICTURE_ROW + ((PICTURE_ROWS - rows.size) / 2)

            rows.each.with_index(first_row) { |text, row| @canvas.write_centred(text, row:, colour: Colours::WARNING) }
          end

          def write_caption(rom)
            model = MODELS[rom.cgb_support]

            @canvas.write_centred(rom.tags, row: CAPTION_ROW, colour: Colours::QUIET)
            @canvas.write_centred(model, row: MODEL_ROW, colour: Colours::QUIET) if model
          end

          def write_rom(rom, row, in_focus:)
            colour = in_focus ? Colours::HIGHLIGHT : Colours::TEXT

            @canvas.write(PixelFont::CURSOR, column: CURSOR_COLUMN, row:, colour:) if in_focus
            @canvas.write(shortened(rom.name), column: NAME_COLUMN, row:, colour:)
            write_mark(PixelFont::SAVE_MARK, SAVE_COLUMN, row, Colours::WARNING) if rom.has_save
            write_mark(PixelFont::STATE_MARK, STATE_COLUMN, row, Colours::HIGHLIGHT) if rom.has_states
          end

          # The games of a series often differ only at the end of their names.
          def shortened(name)
            return name if name.size <= NAME_COLUMNS

            side = (NAME_COLUMNS - CUT.size) / 2
            "#{name[0, side]}#{CUT}#{name[-side..]}"
          end

          def write_arrows(cursor)
            last_row = LIST_ROW + LIST_ROWS - 1

            write_mark(PixelFont::MORE_ABOVE, ARROW_COLUMN, LIST_ROW, Colours::QUIET) if cursor.more_above?
            write_mark(PixelFont::MORE_BELOW, ARROW_COLUMN, last_row, Colours::QUIET) if cursor.more_below?
          end

          def write_mark(mark, column, row, colour) = @canvas.write(mark, column:, row:, colour:)
        end
      end
    end
  end
end

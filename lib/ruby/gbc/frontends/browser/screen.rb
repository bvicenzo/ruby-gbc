# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Browser
        # What the list looks like, in rows of 20 letters: the picture of the game in focus at half its size, with what
        # there is to know about it on its right and the name of its file below, and then the titles.
        class Screen
          include Screens

          # In pixels, with some room above and below.
          PICTURE = { left: 8, top: 4 }.freeze
          PICTURE_AREA = { **PICTURE, width: Canvas::WIDTH / 2, height: Canvas::HEIGHT / 2 }.freeze
          # The rows and columns that are inside it.
          PROBLEM_COLUMN = 1
          PROBLEM_ROW = 1
          PROBLEM_COLUMNS = 10
          PROBLEM_ROWS = 8

          DETAILS_COLUMN = 12
          MODEL_ROW = 1
          SAVE_ROW = 3
          STATES_ROW = 4
          FILE_NAME_ROW = 10
          LIST_ROW = 12
          LIST_ROWS = 6
          CURSOR_COLUMN = 0
          TITLE_COLUMN = 1
          # For the games that use the Color.
          COLOR_COLUMN = 18
          ARROW_COLUMN = 19

          MODELS = { none: 'ORIGINAL', optional: 'BOTH', required: 'COLOR' }.freeze
          COLOR_MARK = 'C'
          SAVE = "#{PixelFont::SAVE_MARK} SAVE".freeze
          STATES = "#{PixelFont::STATE_MARK} STATE".freeze

          NO_GAMES = ['NO GAMES IN', 'THIS FOLDER:'].freeze
          NO_GAMES_ROW = 6
          FOLDER_ROW = 9

          # The words of a text, those that are too long for a row of the picture cut.
          PIECE = /\S{1,#{PROBLEM_COLUMNS}}/

          def initialize
            @canvas = Canvas.new
          end

          # `preview` is a picture of the console, or nil when there is none, and `problem` why there is none, or nil.
          # The picture that it gives is always the same Array.
          def list(roms:, cursor:, preview:, problem:)
            @canvas.clear
            draw_picture(preview, problem)
            write_details(roms.fetch(cursor.focus))
            cursor.seen.each_with_index { |place, row| write_title(roms.fetch(place), row, place == cursor.focus) }
            write_arrows(cursor)
            @canvas.frame_buffer
          end

          # For a folder with no games. The end of a long path says more than its start.
          def empty(folder)
            path = PixelFont.printable(folder)

            @canvas.clear
            NO_GAMES.each_with_index { |text, row| @canvas.write(text, column: 1, row: NO_GAMES_ROW + row) }
            @canvas.write(path[-Canvas::COLUMNS..] || path, column: 0, row: FOLDER_ROW, colour: Colours::HIGHLIGHT)
            @canvas.frame_buffer
          end

          private

          def draw_picture(preview, problem)
            @canvas.surround(**PICTURE_AREA, colour: Colours::QUIET)
            @canvas.draw_half(preview, **PICTURE) if preview
            write_problem(problem) if problem
          end

          def write_problem(problem)
            rows_of(PixelFont.printable(problem)).first(PROBLEM_ROWS).each_with_index do |text, row|
              @canvas.write(text, column: PROBLEM_COLUMN, row: PROBLEM_ROW + row, colour: Colours::WARNING)
            end
          end

          def rows_of(text)
            text.scan(PIECE).each_with_object(['']) do |word, rows|
              longer = "#{rows.last} #{word}".strip
              longer.size > PROBLEM_COLUMNS ? rows << word : rows[-1] = longer
            end
          end

          def write_details(rom)
            model = MODELS[rom.cgb_support]
            @canvas.write(model, column: DETAILS_COLUMN, row: MODEL_ROW) if model
            @canvas.write(SAVE, column: DETAILS_COLUMN, row: SAVE_ROW, colour: Colours::QUIET) if rom.has_save
            @canvas.write(STATES, column: DETAILS_COLUMN, row: STATES_ROW, colour: Colours::QUIET) if rom.has_states
            @canvas.write(rom.file_name, column: 0, row: FILE_NAME_ROW, colour: Colours::QUIET)
          end

          def write_title(rom, row, in_focus)
            colour = in_focus ? Colours::HIGHLIGHT : Colours::TEXT
            title = rom.title[0, COLOR_COLUMN - TITLE_COLUMN - 1]

            @canvas.write(PixelFont::CURSOR, column: CURSOR_COLUMN, row: LIST_ROW + row, colour:) if in_focus
            @canvas.write(title, column: TITLE_COLUMN, row: LIST_ROW + row, colour:)
            return unless %i[optional required].include?(rom.cgb_support)

            @canvas.write(COLOR_MARK, column: COLOR_COLUMN, row: LIST_ROW + row, colour: Colours::QUIET)
          end

          def write_arrows(cursor)
            @canvas.write(PixelFont::MORE_ABOVE, column: ARROW_COLUMN, row: LIST_ROW) if cursor.more_above?
            return unless cursor.more_below?

            @canvas.write(PixelFont::MORE_BELOW, column: ARROW_COLUMN, row: LIST_ROW + LIST_ROWS - 1)
          end
        end
      end
    end
  end
end

# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Screens
        # The letters of the menus: capitals, digits, punctuation and a few signs, each of 5 × 7 pixels in a cell of 8 ×
        # 8, the size of a tile of the console. What a letter does not colour stays as it was. The shapes are those of
        # ruby-nes.
        module PixelFont
          CELL_SIZE = 8
          # The column of the cell where a letter starts, so that there is room between two of them.
          FIRST_COLUMN = 1
          COLOURED = '#'
          # Unicode writes an accented letter as the letter and one of these.
          ACCENTS = /\p{Mn}/
          UNKNOWN = '?'

          # There is a save of the game, and there is a state.
          SAVE_MARK = '♥'
          STATE_MARK = '★'
          CURSOR = '▶'
          # The list goes on.
          MORE_ABOVE = '▲'
          MORE_BELOW = '▼'

          # The rows of each one, from the top.
          GLYPH_ROWS = {
            ' ' => %w[..... ..... ..... ..... ..... ..... .....],
            'A' => %w[.###. #...# #...# ##### #...# #...# #...#],
            'B' => %w[####. #...# #...# ####. #...# #...# ####.],
            'C' => %w[.###. #...# #.... #.... #.... #...# .###.],
            'D' => %w[####. #...# #...# #...# #...# #...# ####.],
            'E' => %w[##### #.... #.... ####. #.... #.... #####],
            'F' => %w[##### #.... #.... ####. #.... #.... #....],
            'G' => %w[.###. #...# #.... #.### #...# #...# .####],
            'H' => %w[#...# #...# #...# ##### #...# #...# #...#],
            'I' => %w[.###. ..#.. ..#.. ..#.. ..#.. ..#.. .###.],
            'J' => %w[..### ...#. ...#. ...#. ...#. #..#. .##..],
            'K' => %w[#...# #..#. #.#.. ##... #.#.. #..#. #...#],
            'L' => %w[#.... #.... #.... #.... #.... #.... #####],
            'M' => %w[#...# ##.## #.#.# #.#.# #...# #...# #...#],
            'N' => %w[#...# #...# ##..# #.#.# #..## #...# #...#],
            'O' => %w[.###. #...# #...# #...# #...# #...# .###.],
            'P' => %w[####. #...# #...# ####. #.... #.... #....],
            'Q' => %w[.###. #...# #...# #...# #.#.# #..#. .##.#],
            'R' => %w[####. #...# #...# ####. #.#.. #..#. #...#],
            'S' => %w[.#### #.... #.... .###. ....# ....# ####.],
            'T' => %w[##### ..#.. ..#.. ..#.. ..#.. ..#.. ..#..],
            'U' => %w[#...# #...# #...# #...# #...# #...# .###.],
            'V' => %w[#...# #...# #...# #...# #...# .#.#. ..#..],
            'W' => %w[#...# #...# #...# #.#.# #.#.# #.#.# .#.#.],
            'X' => %w[#...# #...# .#.#. ..#.. .#.#. #...# #...#],
            'Y' => %w[#...# #...# .#.#. ..#.. ..#.. ..#.. ..#..],
            'Z' => %w[##### ....# ...#. ..#.. .#... #.... #####],
            '0' => %w[.###. #...# #..## #.#.# ##..# #...# .###.],
            '1' => %w[..#.. .##.. ..#.. ..#.. ..#.. ..#.. .###.],
            '2' => %w[.###. #...# ....# ...#. ..#.. .#... #####],
            '3' => %w[##### ...#. ..#.. ...#. ....# #...# .###.],
            '4' => %w[...#. ..##. .#.#. #..#. ##### ...#. ...#.],
            '5' => %w[##### #.... ####. ....# ....# #...# .###.],
            '6' => %w[..##. .#... #.... ####. #...# #...# .###.],
            '7' => %w[##### ....# ...#. ..#.. .#... .#... .#...],
            '8' => %w[.###. #...# #...# .###. #...# #...# .###.],
            '9' => %w[.###. #...# #...# .#### ....# ...#. .##..],
            '.' => %w[..... ..... ..... ..... ..... .##.. .##..],
            ',' => %w[..... ..... ..... ..... .##.. ..#.. .#...],
            ';' => %w[..... .##.. .##.. ..... .##.. ..#.. .#...],
            ':' => %w[..... .##.. .##.. ..... .##.. .##.. .....],
            "'" => %w[..#.. ..#.. .#... ..... ..... ..... .....],
            '"' => %w[.#.#. .#.#. ..... ..... ..... ..... .....],
            '-' => %w[..... ..... ..... ##### ..... ..... .....],
            '_' => %w[..... ..... ..... ..... ..... ..... #####],
            '+' => %w[..... ..#.. ..#.. ##### ..#.. ..#.. .....],
            '=' => %w[..... ..... ##### ..... ##### ..... .....],
            '*' => %w[..... #.#.# .###. ##### .###. #.#.# .....],
            '!' => %w[..#.. ..#.. ..#.. ..#.. ..#.. ..... ..#..],
            '?' => %w[.###. #...# ....# ...#. ..#.. ..... ..#..],
            '&' => %w[.##.. #..#. #.#.. .#... #.#.# #..#. .##.#],
            '#' => %w[.#.#. .#.#. ##### .#.#. ##### .#.#. .#.#.],
            '$' => %w[..#.. .#### #.#.. .###. ..#.# ####. ..#..],
            '%' => %w[##... ##..# ...#. ..#.. .#... #..## ...##],
            '/' => %w[..... ....# ...#. ..#.. .#... #.... .....],
            '(' => %w[...#. ..#.. .#... .#... .#... ..#.. ...#.],
            ')' => %w[.#... ..#.. ...#. ...#. ...#. ..#.. .#...],
            '[' => %w[.###. .#... .#... .#... .#... .#... .###.],
            ']' => %w[.###. ...#. ...#. ...#. ...#. ...#. .###.],
            SAVE_MARK => %w[..... .#.#. ##### ##### .###. ..#.. .....],
            STATE_MARK => %w[..#.. ..#.. ##### .###. .#.#. #...# .....],
            CURSOR => %w[.#... .##.. .###. .#### .###. .##.. .#...],
            MORE_ABOVE => %w[..... ..#.. .###. ##### ..... ..... .....],
            MORE_BELOW => %w[..... ..... ..... ##### .###. ..#.. .....]
          }.freeze
          # The same as the places that are coloured, each a column and a row of the cell.
          PIXELS = GLYPH_ROWS.transform_values do |rows|
            rows.each_with_index.flat_map do |pixels, row|
              columns = pixels.each_char.with_index.filter_map { |pixel, column| column if pixel == COLOURED }
              columns.map { |column| [FIRST_COLUMN + column, row] }
            end
          end
          PIXELS.freeze

          # Writes on a picture (docs/architecture.md, Frame buffer contract), with the top left corner of the first
          # cell at `left` and `top`. All of the text has to be `printable` and to fit. Raises KeyError at a letter that
          # is not here.
          def self.draw(text, frame_buffer, left:, top:, colour:)
            text.each_char.with_index do |letter, place|
              PIXELS.fetch(letter).each do |column, row|
                pixel = ((top + row) * Ppu::Picture::WIDTH) + left + (place * CELL_SIZE) + column
                frame_buffer[pixel] = colour
              end
            end
          end

          # The text with the letters that are here: in capitals, with no accents, and with a question mark for any
          # other. The bytes that are not text become question marks too.
          def self.printable(text)
            text
              .scrub(UNKNOWN)
              .unicode_normalize(:nfd)
              .gsub(ACCENTS, '')
              .upcase
              .gsub(/./m) { |letter| GLYPH_ROWS.has_key?(letter) ? letter : UNKNOWN }
          end
        end
      end
    end
  end
end

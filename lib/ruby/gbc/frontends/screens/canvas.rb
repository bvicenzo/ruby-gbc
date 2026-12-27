# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Screens
        # What a menu draws on: a picture with the colours of a game's (docs/architecture.md, Frame buffer contract),
        # but twice as wide and twice as high, so that the names of the games fit. Text is on a grid of 40 × 36 cells,
        # and the rest is in pixels.
        class Canvas
          TIMES = 2
          WIDTH = Ppu::Picture::WIDTH * TIMES
          HEIGHT = Ppu::Picture::HEIGHT * TIMES
          CELL_SIZE = PixelFont::CELL_SIZE
          COLUMNS = WIDTH / CELL_SIZE
          ROWS = HEIGHT / CELL_SIZE

          # Always the same Array.
          attr_reader :frame_buffer

          def initialize(background: Colours::BACKGROUND)
            @background = background
            @frame_buffer = Array.new(WIDTH * HEIGHT, background)
          end

          def clear
            @frame_buffer.fill(@background)
          end

          def copy(picture)
            @frame_buffer.replace(picture)
          end

          # The text has to be `PixelFont.printable`. What does not fit in the row is left out.
          def write(text, column:, row:, colour: Colours::TEXT)
            seen = text[0, COLUMNS - column]

            PixelFont.draw(seen, @frame_buffer, left: column * CELL_SIZE, top: row * CELL_SIZE, colour:)
          end

          # The same in the middle of some columns, which are those of the whole row if none are given.
          def write_centred(text, row:, colour: Colours::TEXT, columns: 0...COLUMNS)
            seen = text[0, columns.size]

            write(seen, column: columns.first + ((columns.size - seen.size) / 2), row:, colour:)
          end

          def fill(left:, top:, width:, height:, colour:)
            height.times { |row| @frame_buffer.fill(colour, ((top + row) * WIDTH) + left, width) }
          end

          # A line of one pixel around an area, just outside it.
          def surround(left:, top:, width:, height:, colour:)
            [top - 1, top + height].each { |row| fill(left: left - 1, top: row, width: width + 2, height: 1, colour:) }
            [left - 1, left + width].each { |column| fill(left: column, top:, width: 1, height:, colour:) }
          end

          # A picture of the console.
          def draw(picture, left:, top:)
            picture.each_slice(Ppu::Picture::WIDTH).with_index(top) do |line, row|
              @frame_buffer[(row * WIDTH) + left, line.size] = line
            end
          end
        end
      end
    end
  end
end

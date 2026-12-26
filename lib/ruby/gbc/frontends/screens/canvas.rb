# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Screens
        # What a menu draws on: a picture like those of a game (docs/architecture.md, Frame buffer contract). Text is on
        # a grid of 20 × 18 cells, and the rest is in pixels.
        class Canvas
          WIDTH = Ppu::Picture::WIDTH
          HEIGHT = Ppu::Picture::HEIGHT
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

          def fill(left:, top:, width:, height:, colour:)
            height.times { |row| @frame_buffer.fill(colour, ((top + row) * WIDTH) + left, width) }
          end

          # A line of one pixel around an area, just outside it.
          def surround(left:, top:, width:, height:, colour:)
            [top - 1, top + height].each { |row| fill(left: left - 1, top: row, width: width + 2, height: 1, colour:) }
            [left - 1, left + width].each { |column| fill(left: column, top:, width: 1, height:, colour:) }
          end

          # A picture at half its size: one pixel in two, of one line in two.
          def draw_half(picture, left:, top:)
            (HEIGHT / 2).times do |row|
              source = row * 2 * WIDTH
              target = ((top + row) * WIDTH) + left
              (WIDTH / 2).times { |column| @frame_buffer[target + column] = picture[source + (column * 2)] }
            end
          end
        end
      end
    end
  end
end

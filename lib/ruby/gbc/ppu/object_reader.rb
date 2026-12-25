# frozen_string_literal: true

module Ruby
  module Gbc
    class Ppu
      # Reads the objects of a line, one at a time, when the pixels get to the first column of each. Meanwhile no pixel
      # comes out, which is why objects make a line take longer
      # (https://gbdev.io/pandocs/Rendering.html#obj-penalty-algorithm). Plan 14 has the table of the dots.
      class ObjectReader
        # Where they are in the 4 bytes of an object, after Y and X.
        TILE = 2
        ATTRIBUTES = 3
        # https://gbdev.io/pandocs/OAM.html#byte-3--attributesflags
        UPSIDE_DOWN = Bits::BIT_6

        # The dots of an object. The high byte is read right after the last, in the same dot in which something else
        # starts.
        ATTRIBUTES_READ = 1
        LOW_READ = 4
        LAST_DOT = 5
        DOTS = LAST_DOT + 1

        TILE_SHIFT = 4
        BYTES_PER_ROW = 2
        ROW_MASK = ObjectSearch::HEIGHT - 1
        TALL_ROW_MASK = ObjectSearch::TALL_HEIGHT - 1
        # The number of the first tile of a tall object is even. If its lowest bit is on, the console ignores it
        # (https://gbdev.io/pandocs/OAM.html#byte-2--tile-index).
        EVEN_TILE_MASK = 0xFE

        # An X that no pixel gets to.
        NO_COLUMN = 0x100

        # The X of the next object to be read, or `NO_COLUMN`.
        attr_reader :next_column

        # The PPU reads the memories directly, because the locks are for the CPU. `line` gets the pixels.
        def initialize(video_bytes:, object_bytes:, line:)
          @video_bytes = video_bytes
          @object_bytes = object_bytes
          @line = line
          @enabled = true
          @tile = 0
          @attributes = 0
          @low_bits = 0
          @search = nil
          forget_line
        end

        # Takes the objects that a search found, the leftmost first.
        def start_line(search)
          @search = search
          forget_line
          find_next_column
          @line.clear
        end

        def reading? = @reading

        # The objects went on or off. If one is being read, it is given up
        # (https://gbdev.io/pandocs/LCDC.html#lcdc1--obj-enable).
        def enabled=(enabled)
          @enabled = enabled
          @reading = false unless enabled
        end

        # The next pixel to come out is in this column, given as an X. If an object starts there, its reading starts.
        def look_at(column)
          move_on while @next_column < column
          return unless @next_column == column && @enabled

          @reading = true
          @dot = 0
        end

        # Whether at least one of its dots is over.
        def started? = @dot > 0

        # One dot of the reading.
        def advance
          case @dot
          when ATTRIBUTES_READ then read_attributes
          when LOW_READ then @low_bits = BackgroundFetcher::LOW_BITS[@video_bytes[row_address]]
          when LAST_DOT
            @reading = false
            @finishing = true
          end
          @dot += 1
        end

        # How many dots the object still takes.
        def dots_left = DOTS - @dot

        # All of them at once.
        def read_rest
          advance while @reading
        end

        # Reads the last byte of the object whose dots are over, if there is one, and lays its pixels.
        def finish
          return unless @finishing

          lay(@video_bytes[row_address + 1])
          @finishing = false
          move_on
        end

        private

        # Joins the last byte to the one that came before.
        def lay(last_byte)
          colour_numbers = @low_bits + BackgroundFetcher::HIGH_BITS[last_byte]

          @line.lay(@next_column, colour_numbers, @attributes)
        end

        def forget_line
          @place = 0
          @next_column = NO_COLUMN
          @reading = false
          @finishing = false
          @dot = 0
        end

        def move_on
          @place += 1
          find_next_column
        end

        def find_next_column
          @next_column = @place < @search.size ? @search.columns[@place] : NO_COLUMN
        end

        def read_attributes
          address = @search.addresses[@place]
          @tile = @object_bytes[address + TILE]
          @attributes = @object_bytes[address + ATTRIBUTES]
        end

        # Where the two bytes of the row are in video RAM, with the size that the objects have now. Their tiles are
        # always those of $8000.
        def row_address
          row = @search.rows[@place]
          row ^= TALL_ROW_MASK if (@attributes & UPSIDE_DOWN) != 0 # glossary: flag-set
          tile = @tile
          if @search.tall?
            tile &= EVEN_TILE_MASK # glossary: bits-off
          else
            row &= ROW_MASK # glossary: low-bits
          end

          (tile << TILE_SHIFT) + (row * BYTES_PER_ROW) # glossary: move-bits
        end
      end
    end
  end
end

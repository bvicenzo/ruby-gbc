# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # The queue of the Color, in both of its modes. Its fetcher chooses the column of a tile with one pixel less, unless
      # none has left the queue. It only matters when SCX changes in the middle of a line. No document says so: Mealybug's
      # `m3_scx_low_3_bits` and `m3_scx_high_5_bits` for the CPU CGB C
      # (https://github.com/mattcurrie/mealybug-tearoom-tests), and Gambatte's `scx_during_m3`, show it.
      class PixelQueue < Ppu::PixelQueue
        def advance(line, position)
          super(line, position_for_tile(position))
        end

        def next_tile(line, position)
          super(line, position - 1)
        end

        private

        def read_what_is_left(line, position)
          super(line, position_for_tile(position))
        end

        def position_for_tile(position) = @size == TILE_WIDTH ? position : position - 1
      end
    end
  end
end

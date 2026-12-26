# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      class Window
        # How many pixels of the monitor, in each direction, one of the console takes. It is a whole number, so that all
        # of them are square and have the same size.
        module Scale
          DEFAULT = 4
          SMALLEST = 1
          # Those of the config file. The last one fills the width of a monitor of 8K, 7680 pixels.
          CHOICES = (SMALLEST..48)

          # The one wanted, or the largest that fits a monitor of this size. raylib gives 0 for a size that it does not
          # know.
          def self.fitting(wanted, width:, height:)
            return wanted if width.zero? || height.zero?

            largest = [width / Ppu::Picture::WIDTH, height / Ppu::Picture::HEIGHT].min
            wanted.clamp(SMALLEST, [largest, SMALLEST].max)
          end
        end
      end
    end
  end
end

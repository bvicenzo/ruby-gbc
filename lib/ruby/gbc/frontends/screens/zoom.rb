# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Screens
        # Makes the picture of a game as large as a Canvas, so that a menu can be over it.
        module Zoom
          # A new picture, with four pixels for each one of the console.
          def self.twice(picture)
            picture.each_slice(Ppu::Picture::WIDTH).flat_map do |line|
              wide = Array.new(Canvas::WIDTH) { |column| line[column / Canvas::TIMES] }
              wide * Canvas::TIMES
            end
          end
        end
      end
    end
  end
end

# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      class Window
        # How the picture goes in a window that is not of its size, such as one that fills the monitor. It is always in
        # the middle, and what it leaves is black.
        module Fit
          # Where the picture is, in pixels of the monitor from the top left of the window.
          Placement = Data.define(:left, :top, :width, :height)

          # As large as it can be with its shape. The pixels of the console may differ in size, by one of the monitor.
          LARGEST = 'largest'
          # As large as it can be with all the pixels of the console square and of the same size.
          WHOLE = 'whole'
          # The whole window, whatever the shape.
          STRETCH = 'stretch'
          NAMES = [LARGEST, WHOLE, STRETCH].freeze

          def self.place(fit, width:, height:)
            picture_width, picture_height = size(fit, width, height)

            Placement.new(
              left: (width - picture_width) / 2,
              top: (height - picture_height) / 2,
              width: picture_width,
              height: picture_height
            )
          end

          def self.size(fit, width, height)
            return [width, height] if fit == STRETCH

            times = [Rational(width, Ppu::Picture::WIDTH), Rational(height, Ppu::Picture::HEIGHT)].min
            times = [times.floor, Scale::SMALLEST].max if fit == WHOLE

            [(Ppu::Picture::WIDTH * times).round, (Ppu::Picture::HEIGHT * times).round]
          end
          private_class_method :size
        end
      end
    end
  end
end

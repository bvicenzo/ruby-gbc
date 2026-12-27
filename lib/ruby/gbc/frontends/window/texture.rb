# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      class Window
        # A picture in the memory of the graphics card, with colours of 15 bits as the console has them.
        class Texture
          # raylib has no format for one number of 16 bits. Its format of two channels of 8 bits, one for grey and one
          # for the opacity, takes as much, so half of the number is in each. All the systems that the gem supports put
          # the low byte first.
          FORMAT = :PIXELFORMAT_UNCOMPRESSED_GRAY_ALPHA
          TOP_LEFT = [0, 0].freeze
          NO_ROTATION = 0.0

          # It needs a window that is open.
          def initialize(width:, height:)
            @whole = [0, 0, width, height]
            @memory = FFI::MemoryPointer.new(:uint16, width * height)
            @texture = load(width, height)
          end

          # `colours` has one for each pixel, row by row, and `placement` is a Fit::Placement.
          def draw(colours, placement)
            @memory.put_array_of_uint16(0, colours)
            ::Raylib.UpdateTexture(@texture, @memory)
            ::Raylib.DrawTexturePro(
              @texture,
              ::Raylib::Rectangle.create(*@whole),
              ::Raylib::Rectangle.create(placement.left, placement.top, placement.width, placement.height),
              ::Raylib::Vector2.create(*TOP_LEFT),
              NO_ROTATION,
              ::Raylib::WHITE
            )
          end

          def close = ::Raylib.UnloadTexture(@texture)

          private

          def load(width, height)
            image = ::Raylib::Image.new
            image[:data] = @memory
            image[:width] = width
            image[:height] = height
            image[:mipmaps] = 1
            image[:format] = ::Raylib.const_get(FORMAT)
            ::Raylib.LoadTextureFromImage(image)
          end
        end
      end
    end
  end
end

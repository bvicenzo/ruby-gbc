# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      class Window
        # The picture of the console on the graphics card. The colours go there as the console has them, 15 bits each,
        # and a small program of the card, a shader, turns them into what the monitor shows. In Ruby that would take a
        # good part of the time of a frame.
        class Picture
          # raylib has no format for one number of 16 bits. Its format of two channels of 8 bits, one for grey and one
          # for the opacity, takes as much, so half of the number is in each. All the systems that the gem supports put
          # the low byte first.
          FORMAT = :PIXELFORMAT_UNCOMPRESSED_GRAY_ALPHA

          # It does the same as Frontends::Png: from 5 bits to 8, the highest bits fill the new ones. Its inputs and its
          # output have the names that raylib gives them.
          SHADER = <<~GLSL
            #version 330
            in vec2 fragTexCoord;
            uniform sampler2D texture0;
            out vec4 finalColor;

            float channel(int colour, int position) {
              int level = (colour >> position) & 31;
              return float((level << 3) | (level >> 2)) / 255.0;
            }

            void main() {
              ivec2 pixel = ivec2(fragTexCoord * vec2(textureSize(texture0, 0)));
              vec4 bytes = round(texelFetch(texture0, pixel, 0) * 255.0);
              int colour = int(bytes.r) | (int(bytes.a) << 8);
              finalColor = vec4(channel(colour, 0), channel(colour, 5), channel(colour, 10), 1.0);
            }
          GLSL

          TOP_LEFT = [0, 0].freeze
          NO_ROTATION = 0.0

          # It needs a window that is open. Raises NotAvailable.
          def initialize(shader: SHADER)
            @shader = ::Raylib.LoadShaderFromMemory(nil, shader)
            # When a shader does not work, raylib gives its own.
            raise NotAvailable, 'the graphics card does not take the shader' if default?(@shader)

            @memory = FFI::MemoryPointer.new(:uint16, Ppu::Picture::WIDTH * Ppu::Picture::HEIGHT)
            @texture = load_texture
          end

          def draw(frame_buffer, scale:)
            @memory.put_array_of_uint16(0, frame_buffer)
            ::Raylib.UpdateTexture(@texture, @memory)

            ::Raylib.BeginShaderMode(@shader)
            ::Raylib.DrawTextureEx(@texture, ::Raylib::Vector2.create(*TOP_LEFT), NO_ROTATION, scale, ::Raylib::WHITE)
            ::Raylib.EndShaderMode
          end

          def close
            ::Raylib.UnloadTexture(@texture)
            ::Raylib.UnloadShader(@shader)
          end

          private

          def default?(shader)
            !::Raylib.IsShaderValid(shader) || shader[:id] == ::Raylib.rlGetShaderIdDefault
          end

          def load_texture
            image = ::Raylib::Image.new
            image[:data] = @memory
            image[:width] = Ppu::Picture::WIDTH
            image[:height] = Ppu::Picture::HEIGHT
            image[:mipmaps] = 1
            image[:format] = ::Raylib.const_get(FORMAT)
            ::Raylib.LoadTextureFromImage(image)
          end
        end
      end
    end
  end
end

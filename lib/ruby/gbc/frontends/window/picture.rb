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

          # The two halves of a shader. Between them goes `shown`, which turns the levels of red, green and blue, 0 to
          # 31, into what the monitor shows, 0.0 to 1.0. The inputs and the output have the names that raylib gives
          # them.
          SHADER_START = <<~GLSL
            #version 330
            in vec2 fragTexCoord;
            uniform sampler2D texture0;
            out vec4 finalColor;
          GLSL
          SHADER_END = <<~GLSL
            void main() {
              ivec2 pixel = ivec2(fragTexCoord * vec2(textureSize(texture0, 0)));
              vec4 bytes = round(texelFetch(texture0, pixel, 0) * 255.0);
              int colour = int(bytes.r) | (int(bytes.a) << 8);
              finalColor = vec4(shown(ivec3(colour, colour >> 5, colour >> 10) & 31), 1.0);
            }
          GLSL

          # It does the same as Frontends::Png: from 5 bits to 8, the highest bits fill the new ones.
          SHADER = [SHADER_START, <<~GLSL, SHADER_END].join
            vec3 shown(ivec3 levels) {
              return vec3((levels << 3) | (levels >> 2)) / 255.0;
            }
          GLSL

          # The screen of the Color is not like a monitor: the levels from 16 on are all bright, and its colours mix
          # (https://gbdev.io/pandocs/Palettes.html#rgb-translation-by-cgbs). The numbers are those of SameBoy: a curve
          # for the levels, and a quarter of the green comes from the blue
          # (https://github.com/LIJI32/SameBoy/blob/master/Core/display.c, `GB_convert_rgb15`, its mode
          # `MODERN_BALANCED`). White stays white, though on that screen, which has no light, it is a light grey.
          SHADER_OF_THE_COLOR = [SHADER_START, <<~GLSL, SHADER_END].join
            const int CURVE[32] = int[32](
              0, 6, 12, 20, 28, 36, 45, 56, 66, 76, 88, 100, 113, 125, 137, 149,
              161, 172, 182, 192, 202, 210, 218, 225, 232, 238, 243, 247, 250, 252, 254, 255
            );
            // Light adds up in proportion to a power of the numbers of a monitor. The true one, 2.2, would make the
            // blues too pale.
            const float GAMMA = 1.6;

            vec3 shown(ivec3 levels) {
              vec3 colour = vec3(CURVE[levels.r], CURVE[levels.g], CURVE[levels.b]) / 255.0;
              float green = pow((pow(colour.g, GAMMA) * 3.0 + pow(colour.b, GAMMA)) / 4.0, 1.0 / GAMMA);
              return vec3(colour.r, green, colour.b);
            }
          GLSL

          WHOLE_PICTURE = [0, 0, Ppu::Picture::WIDTH, Ppu::Picture::HEIGHT].freeze
          TOP_LEFT = [0, 0].freeze
          NO_ROTATION = 0.0

          # It needs a window that is open. Raises NotAvailable.
          def initialize(shader: SHADER)
            @plain_shader = load_shader(shader)
            @shader = @plain_shader
            @shader_of_the_color = nil
            @memory = FFI::MemoryPointer.new(:uint16, Ppu::Picture::WIDTH * Ppu::Picture::HEIGHT)
            @texture = load_texture
          end

          # From now on, imitates the screen of the Color, or does not. Raises NotAvailable.
          def correct_colours(wanted)
            @shader = wanted ? shader_of_the_color : @plain_shader
          end

          # `placement` is a Fit::Placement.
          def draw(frame_buffer, placement)
            @memory.put_array_of_uint16(0, frame_buffer)
            ::Raylib.UpdateTexture(@texture, @memory)

            ::Raylib.BeginShaderMode(@shader)
            ::Raylib.DrawTexturePro(
              @texture,
              ::Raylib::Rectangle.create(*WHOLE_PICTURE),
              ::Raylib::Rectangle.create(placement.left, placement.top, placement.width, placement.height),
              ::Raylib::Vector2.create(*TOP_LEFT),
              NO_ROTATION,
              ::Raylib::WHITE
            )
            ::Raylib.EndShaderMode
          end

          def close
            ::Raylib.UnloadTexture(@texture)
            [@plain_shader, @shader_of_the_color].compact.each { |shader| ::Raylib.UnloadShader(shader) }
          end

          private

          # Most sessions have no use for it, so it is made when somebody asks for it.
          def shader_of_the_color = @shader_of_the_color ||= load_shader(SHADER_OF_THE_COLOR)

          def load_shader(source)
            shader = ::Raylib.LoadShaderFromMemory(nil, source)
            # When a shader does not work, raylib gives its own.
            raise NotAvailable, 'the graphics card does not take the shader' if default?(shader)

            shader
          end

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

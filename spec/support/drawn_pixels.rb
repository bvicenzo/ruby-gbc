# frozen_string_literal: true

# What a block draws with raylib, read back from the graphics card. It is drawn on a picture in its memory and not on the
# window, whose pixels are undefined once they have been shown. It needs a window that is open.
class DrawnPixels
  # Red, green, blue and opacity.
  BYTES_PER_PIXEL = 4

  def initialize(width:, height:)
    @width = width
    @height = height
  end

  # The rows from the top, each with the [red, green, blue] of its pixels.
  def rows(&)
    target = Raylib.LoadRenderTexture(@width, @height)
    draw_on(target, &)
    # The graphics card counts the rows from the bottom.
    bytes_of(target).each_slice(BYTES_PER_PIXEL).map { |pixel| pixel.first(3) }.each_slice(@width).to_a.reverse
  ensure
    Raylib.UnloadRenderTexture(target)
  end

  private

  def draw_on(target)
    Raylib.BeginTextureMode(target)
    Raylib.ClearBackground(Raylib::BLACK)
    yield
    Raylib.EndTextureMode
  end

  def bytes_of(target)
    image = Raylib.LoadImageFromTexture(target[:texture])
    image[:data].read_bytes(@width * @height * BYTES_PER_PIXEL).bytes
  ensure
    Raylib.UnloadImage(image)
  end
end

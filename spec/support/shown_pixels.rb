# frozen_string_literal: true

# What a window is about to show, read just before it is shown: after that, its pixels are undefined. It needs a window
# that is open.
module ShownPixels
  # Red, green, blue and opacity.
  BYTES_PER_PIXEL = 4

  # The [red, green, blue] of each pixel that the block draws, in rows from the top.
  def shown_pixels
    pixels = nil
    allow(Raylib).to receive(:EndDrawing).and_wrap_original do |end_drawing|
      # raylib keeps what it has to draw until the end.
      Raylib.rlDrawRenderBatchActive
      pixels = ShownPixels.read
      end_drawing.call
    end
    yield

    pixels
  end

  def self.read
    image = Raylib.LoadImageFromScreen
    bytes = image[:data].read_bytes(image[:width] * image[:height] * BYTES_PER_PIXEL).bytes

    bytes.each_slice(BYTES_PER_PIXEL).map { |pixel| pixel.first(3) }.each_slice(image[:width]).to_a
  ensure
    Raylib.UnloadImage(image)
  end
end

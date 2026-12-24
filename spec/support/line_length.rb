# frozen_string_literal: true

# Draws one line, and says how many dots it takes from the first in which the fetcher works to the last pixel.
class LineLength
  # A line with nothing in it: 160 pixels, and the 8 of no tile.
  PLAIN = 168
  # The background, the objects and the window are on, and the tiles come from $8000.
  CONTROL = 0b1011_0011

  # `objects` has the X of each object of the line.
  def initialize(scroll_x: 0, window_x: 166 + 1, objects: [], control: CONTROL)
    object_bytes = ObjectMemoryImage.with(*objects.map { |column| [16, column, 0, 0] })
    picture = Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3])
    @renderer = RendererBuilder.with_objects(video_bytes: VideoMemoryImage.with({}), object_bytes:, picture:)
    @renderer.change_control(0, control)
    @renderer.change_scroll_x(0, scroll_x)
    @renderer.change_window_x(0, window_x)
    @renderer.start(0)
  end

  # Beyond those of a plain line.
  def extra_dots
    first_dot = Ruby::Gbc::Ppu::Renderer::START

    (first_dot..456).find { |dot| @renderer.line_drawn?(0, dot) } - first_dot - PLAIN
  end
end

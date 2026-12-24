# frozen_string_literal: true

# The renderer draws the same line in two ways: a tile at a time, and dot by dot. This draws the same frame both ways,
# with one write in the middle of a line, and says where the pictures differ. To go dot by dot it is enough to ask the
# renderer to catch up with each dot, because then no whole tile is ever due.
class DrawingPaths
  LINE = 2
  # From before the drawing of a line starts to after it ends.
  DOTS = (76..276)
  FINE_SCROLLS = (0..7)
  DOTS_PER_LINE = Ruby::Gbc::Ppu::FrameTiming::DOTS_PER_LINE

  # `change` is a method of the renderer that takes a dot and a value.
  def initialize(video_bytes, change:, value:)
    @video_bytes = video_bytes
    @change = change
    @value = value
  end

  # The fine scroll and the dot of each write that gave two different pictures.
  def differences
    FINE_SCROLLS.to_a.product(DOTS.to_a).reject do |fine_scroll, dot|
      picture(fine_scroll, dot, step: 4 * DOTS_PER_LINE) == picture(fine_scroll, dot, step: 1)
    end
  end

  private

  def picture(fine_scroll, dot_in_line, step:)
    picture = Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3])
    renderer = renderer_for(picture, fine_scroll)
    dot_of_write = (LINE * DOTS_PER_LINE) + dot_in_line

    catch_up(renderer, from: 0, to: dot_of_write - 1, step:)
    renderer.public_send(@change, dot_of_write, @value)
    catch_up(renderer, from: dot_of_write + 1, to: (LINE + 2) * DOTS_PER_LINE, step:)

    picture.drawn_frame
  end

  def renderer_for(picture, fine_scroll)
    fetcher = Ruby::Gbc::Ppu::BackgroundFetcher.new(@video_bytes)
    renderer = Ruby::Gbc::Ppu::Renderer.new(fetcher:, picture:)
    renderer.change_scroll_x(0, fine_scroll)
    renderer.start(0)

    renderer
  end

  def catch_up(renderer, from:, to:, step:)
    from.step(to, step) { |dot| renderer.catch_up(dot) }
    renderer.catch_up(to)
  end
end

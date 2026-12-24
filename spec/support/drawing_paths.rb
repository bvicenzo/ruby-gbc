# frozen_string_literal: true

# The renderer draws the same line in two ways: a tile at a time, and dot by dot. This draws the same lines both ways,
# with one write in the middle of a line, and says where the pictures differ. To go dot by dot it is enough to ask the
# renderer to catch up with each dot, because then no whole tile is ever due.
class DrawingPaths
  # The line of the write, and how many are drawn: the last one shows what the write left behind.
  LINE = 2
  LINES = 4
  # From before the drawing of a line starts to after it ends.
  DOTS = (76..276)
  FINE_SCROLLS = (0..7)
  # Up to the first values with which the window is out of the screen.
  WINDOW_COLUMNS = (0..168)
  # Up to the first values with which an object is out of the screen. With them all, a few fine scrolls are enough to
  # put the tiles of the background in every place under the object.
  OBJECT_COLUMNS = (0..169)
  FINE_SCROLLS_UNDER_OBJECTS = [0, 3, 7].freeze
  # A palette with a shade of its own for each colour number.
  OBJECT_PALETTE = 0b11_10_01_00
  DOTS_PER_LINE = Ruby::Gbc::Ppu::FrameTiming::DOTS_PER_LINE

  # The registers when the lines start, by the method of the renderer that changes each. LCDC has the background on, and
  # its tiles at $8000.
  REGISTERS = { change_control: 0b1001_0001, change_window_x: 0, change_window_y: 0 }.freeze

  # `change` is a method of the renderer that takes a dot and a value. `registers` has what differs from `REGISTERS`.
  def initialize(video_bytes, object_bytes: ObjectMemoryImage.with, change: :change_scroll_y, value: 0, registers: {})
    @video_bytes = video_bytes
    @object_bytes = object_bytes
    @change = change
    @value = value
    @registers = REGISTERS.merge(registers)
  end

  # The fine scroll and the dot of each write that gave two different pictures.
  def differences
    FINE_SCROLLS.to_a.product(DOTS.to_a).reject do |fine_scroll, dot|
      registers = @registers.merge(change_scroll_x: fine_scroll)

      same_picture?(registers, (LINE * DOTS_PER_LINE) + dot)
    end
  end

  # The fine scroll and the WX that gave two different pictures, with the write in a dot that draws nothing.
  def differences_by_window_column
    FINE_SCROLLS.to_a.product(WINDOW_COLUMNS.to_a).reject do |fine_scroll, window_x|
      registers = @registers.merge(change_scroll_x: fine_scroll, change_window_x: window_x)

      same_picture?(registers, LINE * DOTS_PER_LINE)
    end
  end

  # The fine scroll and the X of the first object that gave two different pictures.
  def differences_by_object_column
    FINE_SCROLLS_UNDER_OBJECTS.product(OBJECT_COLUMNS.to_a).reject do |fine_scroll, object_column|
      registers = @registers.merge(change_scroll_x: fine_scroll)
      @object_bytes[Ruby::Gbc::Ppu::ObjectSearch::X] = object_column

      same_picture?(registers, LINE * DOTS_PER_LINE)
    end
  end

  private

  def same_picture?(registers, dot_of_write)
    picture(registers, dot_of_write, step: LINES * DOTS_PER_LINE) == picture(registers, dot_of_write, step: 1)
  end

  def picture(registers, dot_of_write, step:)
    picture = Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3])
    renderer = renderer_for(picture, registers)

    catch_up(renderer, from: 0, to: dot_of_write - 1, step:)
    write(renderer, dot_of_write)
    catch_up(renderer, from: dot_of_write + 1, to: LINES * DOTS_PER_LINE, step:)

    picture.drawn_frame
  end

  def renderer_for(picture, registers)
    renderer = RendererBuilder.with_objects(video_bytes: @video_bytes, object_bytes: @object_bytes, picture:)
    renderer.change_object_palette(0, 0, OBJECT_PALETTE)
    registers.each { |change, value| renderer.public_send(change, 0, value) }
    renderer.start(0)

    renderer
  end

  # The objects have two palettes, and here the one that changes is always the first.
  def write(renderer, dot)
    return renderer.change_object_palette(dot, 0, @value) if @change == :change_object_palette

    renderer.public_send(@change, dot, @value)
  end

  def catch_up(renderer, from:, to:, step:)
    from.step(to, step) { |dot| renderer.catch_up(dot) }
    renderer.catch_up(to)
  end
end

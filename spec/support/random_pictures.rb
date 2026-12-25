# frozen_string_literal: true

# Draws the first lines of a frame while registers are written at random moments, both with leaps and dot by dot, and
# says in which of many such pictures the two differ, or the end of the last line does. `DrawingPaths` tries every dot of
# one write, and this tries what happens between many. The seeds are fixed, so a failure comes back.
class RandomPictures
  LINES = 4
  DOTS_PER_LINE = Ruby::Gbc::Ppu::FrameTiming::DOTS_PER_LINE
  WRITES = (2..14)
  # Half of the writes have another right after them, in fewer dots than a tile takes.
  DOTS_UNTIL_NEXT_WRITE = (1..7)
  # LCDC with the LCD on and any of the others, and columns near those of the tiles of the window.
  VALUES = {
    change_control: ->(random) { 0b1000_0000 | random.rand(0b1000_0000) },
    change_window_x: ->(random) { random.rand(2).zero? ? random.rand(0..60) : random.rand(140..168) },
    change_window_y: ->(random) { random.rand(0..LINES) },
    change_scroll_x: ->(random) { random.rand(256) },
    change_scroll_y: ->(random) { random.rand(256) },
    change_background_palette: ->(random) { random.rand(256) }
  }.freeze
  # What only the Color has: the place of a colour, and the colour.
  VALUES_OF_THE_COLOR = {
    change_background_colour: ->(random) { [random.rand(32), random.rand(0x8000)] },
    change_object_colour: ->(random) { [random.rand(32), random.rand(0x8000)] }
  }.freeze
  # The window is on, over the background, and there are objects.
  CONTROL = 0b1111_0011

  # `model` is the console that draws them.
  def initialize(seeds, model: Ruby::Gbc::Dmg)
    @seeds = seeds
    @model = model
    @values = model == Ruby::Gbc::Cgb ? VALUES.merge(VALUES_OF_THE_COLOR) : VALUES
  end

  # The seeds whose two pictures are not the same.
  def differences = @seeds.reject { |seed| picture(seed) == picture(seed, dot_by_dot: true) }

  private

  def picture(seed, dot_by_dot: false)
    random = Random.new(seed)
    picture = Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3])
    renderer = renderer_for(random, picture)
    DotByDot.make(renderer) if dot_by_dot

    random_writes(random).each do |dot_of_write, register|
      renderer.public_send(register, dot_of_write, *@values[register].call(random))
    end
    renderer.catch_up(LINES * DOTS_PER_LINE)

    [picture.drawn_frame.first(LINES * Ruby::Gbc::Ppu::Picture::WIDTH), end_of_last_line(renderer)]
  end

  def end_of_last_line(renderer)
    line_start = (LINES - 1) * DOTS_PER_LINE

    (0..DOTS_PER_LINE).bsearch { |dot| renderer.line_drawn?(line_start, line_start + dot) }
  end

  # When each comes, and to which register, in order.
  def random_writes(random)
    dots = Array.new(random.rand(WRITES)) { random.rand(1..(LINES * DOTS_PER_LINE)) }
    dots += dots.select { random.rand(2).zero? }.map { |dot| dot + random.rand(DOTS_UNTIL_NEXT_WRITE) }

    dots.sort.map { |dot| [dot, @values.keys.sample(random:)] }
  end

  def renderer_for(random, picture)
    objects = Array.new(random.rand(4)) { [random.rand(14..18), random.rand(0..168), random.rand(4), random.rand(256)] }
    tiles = Array.new(4 * 16) { random.rand(256) }
    maps = Array.new(2 * 1024) { random.rand(4) }
    video_bytes = VideoMemoryImage.with(0x8000 => tiles, 0x9000 => tiles, 0x9800 => maps)
    video_bytes += second_bank(random) unless @model == Ruby::Gbc::Dmg
    renderer = RendererBuilder
      .with_objects(video_bytes:, object_bytes: ObjectMemoryImage.with(*objects), picture:, model: @model)
    renderer.change_control(0, CONTROL)
    change_all_colours(renderer, random) if @model == Ruby::Gbc::Cgb
    renderer.start(0)

    renderer
  end

  # The attributes of the tiles, and other tiles. In Non-CGB mode it is there, and has only zeros.
  def second_bank(random)
    return VideoMemoryImage.with({}) unless @model == Ruby::Gbc::Cgb

    tiles = Array.new(4 * 16) { random.rand(256) }
    attributes = Array.new(2 * 1024) { random.rand(256) }

    VideoMemoryImage.with(0x8000 => tiles, 0x9000 => tiles, 0x9800 => attributes)
  end

  # Most of the colours are different, so that two pictures are equal only if each pixel has the same palette.
  def change_all_colours(renderer, random)
    32.times do |place|
      renderer.change_background_colour(0, place, random.rand(0x8000))
      renderer.change_object_colour(0, place, random.rand(0x8000))
    end
  end
end

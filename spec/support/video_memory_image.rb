# frozen_string_literal: true

# Builds the 8 KiB of video RAM with a few tiles and maps in it, so that a spec says only what its picture needs.
module VideoMemoryImage
  START = Ruby::Gbc::Ppu::VideoMemory::START
  SIZE = Ruby::Gbc::Ppu::VideoMemory::SIZE

  # `contents` has lists of bytes by the address where each starts; what is in no list is 0.
  def self.with(contents)
    image = Array.new(SIZE, 0)
    contents.each { |address, bytes| image[address - START, bytes.size] = bytes }

    image
  end

  # The two banks of the Color, one after the other.
  def self.with_banks(first, second) = with(first) + with(second)

  # The 16 bytes of a tile with all its 8 rows alike. `low` has the low bit of the colour number of each pixel, and
  # `high` the other.
  def self.tile(low, high) = [low, high] * 8

  # Four tiles, 0 to 3, each of one colour number: its own; and the first map with them in turns, in every row.
  def self.stripes
    solid_tiles = tile(0x00, 0x00) + tile(0xFF, 0x00) + tile(0x00, 0xFF) + tile(0xFF, 0xFF)

    with(0x8000 => solid_tiles, 0x9800 => [0, 1, 2, 3] * 256)
  end

  # The same, and other tiles after them, from the 4 on, given by their bytes.
  def self.stripes_and(tile_bytes)
    image = stripes
    image[4 * 16, tile_bytes.size] = tile_bytes

    image
  end

  # The same four tiles; the first map has only the 3, for a black background, and the second the 1 and the 2 in turns,
  # for the window.
  def self.black_under_stripes
    solid_tiles = tile(0x00, 0x00) + tile(0xFF, 0x00) + tile(0x00, 0xFF) + tile(0xFF, 0xFF)

    with(0x8000 => solid_tiles, 0x9800 => [3] * 1024, 0x9C00 => [1, 2] * 512)
  end
end

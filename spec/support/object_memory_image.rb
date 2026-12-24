# frozen_string_literal: true

# Builds the 160 bytes of OAM, the table of the objects, with a few of them.
module ObjectMemoryImage
  SIZE = Ruby::Gbc::Ppu::ObjectMemory::SIZE

  # `objects` has the 4 bytes of each object, in its order in memory: Y, X, tile and attributes. The others are all 0,
  # which is above the screen.
  def self.with(*objects)
    image = Array.new(SIZE, 0)
    objects.each_with_index { |bytes, number| image[number * bytes.size, bytes.size] = bytes }

    image
  end
end

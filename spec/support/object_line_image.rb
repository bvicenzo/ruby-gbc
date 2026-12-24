# frozen_string_literal: true

# The first line of a screen, with one object in it or with none. All the pixels of the object have the colour number 1.
module ObjectLineImage
  VIDEO_BYTES = VideoMemoryImage.with(0x8010 => VideoMemoryImage.tile(0xFF, 0x00)).freeze

  def self.with_no_object = lay(ObjectMemoryImage.with)

  def self.with_one_object(column:, attributes: 0)
    first_line = Ruby::Gbc::Ppu::ObjectSearch::LINES_BEFORE_SCREEN

    lay(ObjectMemoryImage.with([first_line, column + Ruby::Gbc::Ppu::ObjectLine::COLUMNS_BEFORE_SCREEN, 1, attributes]))
  end

  def self.lay(object_bytes)
    object_line = Ruby::Gbc::Ppu::ObjectLine.new(video_bytes: VIDEO_BYTES, object_bytes:)
    object_line.lay(ObjectSearchResult.of(object_bytes))

    object_line
  end
  private_class_method :lay
end

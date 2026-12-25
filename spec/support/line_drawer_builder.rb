# frozen_string_literal: true

# A line drawer over stripes of 8 pixels, with no objects and no window.
module LineDrawerBuilder
  def self.with(picture:)
    video_bytes = VideoMemoryImage.stripes
    object_bytes = ObjectMemoryImage.with
    object_line = Ruby::Gbc::Ppu::ObjectLine.new

    Ruby::Gbc::Ppu::LineDrawer.new(
      queue: Ruby::Gbc::Ppu::PixelQueue.new(Ruby::Gbc::Ppu::BackgroundFetcher.new(video_bytes)),
      object_search: Ruby::Gbc::Ppu::ObjectSearch.new(object_bytes),
      object_reader: Ruby::Gbc::Ppu::ObjectReader.new(video_bytes:, object_bytes:, line: object_line),
      window: Ruby::Gbc::Ppu::WindowPosition.new,
      mixer: Ruby::Gbc::Ppu::PixelMixer.new(picture:, object_line:)
    )
  end
end

# frozen_string_literal: true

# Joins the parts that a renderer needs, for the specs that look only at what it draws.
module RendererBuilder
  def self.with_no_objects(fetcher:, picture:)
    object_bytes = ObjectMemoryImage.with

    build(fetcher:, video_bytes: VideoMemoryImage.with({}), object_bytes:, picture:)
  end

  def self.with_objects(video_bytes:, object_bytes:, picture:)
    build(fetcher: Ruby::Gbc::Ppu::BackgroundFetcher.new(video_bytes), video_bytes:, object_bytes:, picture:)
  end

  def self.build(fetcher:, video_bytes:, object_bytes:, picture:)
    object_line = Ruby::Gbc::Ppu::ObjectLine.new

    Ruby::Gbc::Ppu::Renderer.new(
      fetcher:,
      object_search: Ruby::Gbc::Ppu::ObjectSearch.new(object_bytes),
      object_reader: Ruby::Gbc::Ppu::ObjectReader.new(video_bytes:, object_bytes:, line: object_line),
      mixer: Ruby::Gbc::Ppu::PixelMixer.new(picture:, object_line:)
    )
  end
  private_class_method :build
end

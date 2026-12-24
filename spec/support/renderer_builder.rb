# frozen_string_literal: true

# Joins the parts that a renderer needs, for the specs that look only at what it draws.
module RendererBuilder
  def self.with_no_objects(fetcher:, picture:)
    object_bytes = ObjectMemoryImage.with
    object_line = Ruby::Gbc::Ppu::ObjectLine.new(video_bytes: VideoMemoryImage.with({}), object_bytes:)
    object_search = Ruby::Gbc::Ppu::ObjectSearch.new(object_bytes)

    Ruby::Gbc::Ppu::Renderer.new(fetcher:, object_search:, object_line:, picture:)
  end

  def self.with_objects(video_bytes:, object_bytes:, picture:)
    Ruby::Gbc::Ppu::Renderer.new(
      fetcher: Ruby::Gbc::Ppu::BackgroundFetcher.new(video_bytes),
      object_search: Ruby::Gbc::Ppu::ObjectSearch.new(object_bytes),
      object_line: Ruby::Gbc::Ppu::ObjectLine.new(video_bytes:, object_bytes:),
      picture:
    )
  end
end

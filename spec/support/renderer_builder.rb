# frozen_string_literal: true

# Joins the parts that a renderer needs, for the specs that look only at what it draws.
module RendererBuilder
  def self.with_no_objects(fetcher:, picture:)
    video_bytes = VideoMemoryImage.with({})
    object_line = Ruby::Gbc::Ppu::ObjectLine.new

    Ruby::Gbc::Ppu::Renderer.new(
      queue: Ruby::Gbc::Ppu::PixelQueue.new(fetcher),
      object_search: Ruby::Gbc::Ppu::ObjectSearch.new(ObjectMemoryImage.with),
      object_reader: Ruby::Gbc::Ppu::ObjectReader
        .new(video_bytes:, object_bytes: ObjectMemoryImage.with, line: object_line),
      window: Ruby::Gbc::Ppu::WindowPosition.new,
      mixer: Ruby::Gbc::Ppu::PixelMixer.new(picture:, object_line:)
    )
  end

  # `model` is one of the consoles, which joins its own parts.
  def self.with_objects(video_bytes:, object_bytes:, picture:, model: Ruby::Gbc::Dmg)
    model.renderer(video_bytes:, object_bytes:, picture:)
  end
end

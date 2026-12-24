# frozen_string_literal: true

# OAM with zeros, at the start of a frame, for the specs that look only at it.
module ObjectMemoryBuilder
  def self.with(clock:, renderer:)
    timing = Ruby::Gbc::Ppu::FrameTiming.new(position: 0, renderer: FixedLineEnds.new)

    Ruby::Gbc::Ppu::ObjectMemory.new(bytes: ObjectMemoryImage.with, clock:, timing:, renderer:)
  end
end

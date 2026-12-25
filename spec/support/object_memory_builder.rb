# frozen_string_literal: true

# OAM with zeros, at the start of a frame, for the specs that look only at it. `area_after` is what the addresses after
# it give: nothing, as on the first model, if nobody says.
module ObjectMemoryBuilder
  def self.with(clock:, renderer:, area_after: Ruby::Gbc::Dmg::AREA_AFTER_OBJECT_MEMORY)
    timing = Ruby::Gbc::Ppu::FrameTiming.new(position: 0, renderer: FixedLineEnds.new)

    Ruby::Gbc::Ppu::ObjectMemory.new(bytes: ObjectMemoryImage.with, clock:, timing:, renderer:, area_after:)
  end
end

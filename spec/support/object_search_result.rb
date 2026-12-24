# frozen_string_literal: true

# What the search of the objects found in one line, when it is over.
module ObjectSearchResult
  def self.of(object_bytes, line: 0, tall: false)
    search = Ruby::Gbc::Ppu::ObjectSearch.new(object_bytes, tall:)
    search.start(line, 0)
    search.catch_up(Ruby::Gbc::Ppu::FrameTiming::DRAWING_START)

    search
  end
end

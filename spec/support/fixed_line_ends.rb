# frozen_string_literal: true

# Takes the place of the renderer for the specs that only have to know when a line ends: here all of them end in the
# same dot, whatever is in them.
class FixedLineEnds
  # `line_end` is in dots from the start of the line.
  def initialize(line_end = 256)
    @line_end = line_end
    @asked_line_start = 0
  end

  def line_drawn?(line_start, dot)
    @asked_line_start = line_start

    dot >= line_start + @line_end
  end

  # That of the last line that somebody asked about.
  def earliest_line_end = @asked_line_start + @line_end
end

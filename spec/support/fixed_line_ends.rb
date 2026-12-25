# frozen_string_literal: true

# Takes the place of the renderer for the specs that only have to know when a line ends: here all of them end in the
# same dot, whatever is in them.
class FixedLineEnds
  # `line_end` is in dots from the start of the line.
  def initialize(line_end = 256)
    @line_end = line_end
  end

  def line_drawn?(line_start, dot) = dot >= line_start + @line_end

  def earliest_line_end(line_start) = line_start + @line_end
end

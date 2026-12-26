# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Screens
        # Where one is in a list, and which part of the list is seen. It stops at both ends, and the list moves only as
        # much as it has to.
        class Cursor
          # The place in the list, from 0 on.
          attr_reader :focus

          # The list has at least one line, and `rows` of them are seen.
          def initialize(size:, rows:, focus: 0)
            @size = size
            @rows = rows
            @focus = 0
            @first_seen = 0
            move(focus)
          end

          # Down when the number is positive.
          def move(lines)
            @focus = (@focus + lines).clamp(0, @size - 1)
            @first_seen = @first_seen.clamp(@focus - @rows + 1, @focus)
          end

          def move_pages(pages) = move(pages * @rows)

          # The places that are seen.
          def seen = @first_seen...[@first_seen + @rows, @size].min

          def more_above? = @first_seen.positive?

          def more_below? = seen.end < @size
        end
      end
    end
  end
end

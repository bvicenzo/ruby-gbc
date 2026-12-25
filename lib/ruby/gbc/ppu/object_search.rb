# frozen_string_literal: true

module Ruby
  module Gbc
    class Ppu
      # Finds the objects of a line, in the mode 2 of the PPU: the first 10 in OAM whose rows include it
      # (https://gbdev.io/pandocs/OAM.html#selection-priority). They are kept in the order of who is in front: the
      # leftmost first, and of two in the same column, the first in memory
      # (https://gbdev.io/pandocs/OAM.html#drawing-priority).
      #
      # Each object is looked at in a dot of its own, so what changes in the middle of the search counts only for those
      # that come after it. Like the renderer, it works late: it looks at them when somebody asks it to catch up.
      class ObjectSearch
        LIMIT = 10
        BYTES_PER_OBJECT = 4
        OBJECTS = ObjectMemory::SIZE / BYTES_PER_OBJECT
        # Where X is, after Y, in the bytes of an object.
        X = 1

        # From the start of a line, the dot in which the first object is looked at. SameBoy does it then
        # (GB_display_run, https://github.com/LIJI32/SameBoy/blob/master/Core/display.c), and Gambatte's
        # `sprites/late_sizechange*` judge it.
        FIRST_LOOK = 2
        DOTS_PER_OBJECT = 2

        # The PPU gets OAM back this long after a DMA put the last byte there. Gambatte's `oamdma/late_sp*y_*` judge it.
        DOTS_HIDDEN_AFTER_TRANSFER = 2

        # Y has the line plus 16.
        LINES_BEFORE_SCREEN = 16
        # https://gbdev.io/pandocs/LCDC.html#lcdc2--obj-size
        HEIGHT = 8
        TALL_HEIGHT = 16
        # The rows of the lowest object end here. Y is a byte.
        DIFFERENT_LINES = (1 << 8) + TALL_HEIGHT

        # How many were found.
        attr_reader :size

        # What was found: the X of each object, which of its rows is in the line, and where it is in OAM. Only the first
        # `size` of each list count. The lists are always the same, so that nothing is created in each line.
        attr_reader :columns, :rows, :addresses

        # `object_bytes` is what OAM has. The PPU reads it directly, because the locks are for the CPU.
        def initialize(object_bytes, tall: false)
          @object_bytes = object_bytes
          @lines_with_objects = Array.new(DIFFERENT_LINES, false)
          @lines_known = false
          @columns = Array.new(LIMIT, 0)
          @rows = Array.new(LIMIT, 0)
          @addresses = Array.new(LIMIT, 0)
          self.tall = tall
          @hidden_after = 0
          @hidden_until = 0
          @paused_after = 0
          @paused_until = 0
          start(0, 0)
        end

        # A line starts at some dot of the clock.
        def start(line, dot)
          @first_look = dot + FIRST_LOOK
          @scanned_y = line + LINES_BEFORE_SCREEN
          @looked_at = 0
          @size = 0
        end

        def tall=(tall)
          @height = tall ? TALL_HEIGHT : HEIGHT
          @lines_known = false
        end

        def tall? = @height == TALL_HEIGHT

        # The first line after the LCD goes on has no mode 2, and so no objects.
        def skip_line
          @looked_at = OBJECTS
        end

        # While an OAM DMA runs, the PPU finds nothing (https://gbdev.io/pandocs/OAM_DMA_Transfer.html).
        def hide_objects(after_dot, until_dot)
          @hidden_after = after_dot
          @hidden_until = until_dot + DOTS_HIDDEN_AFTER_TRANSFER
        end

        # Neither does it in some pauses of a change of speed, in which an OAM DMA may be waiting.
        def hide_objects_in_pause(after_dot, until_dot)
          @paused_after = after_dot
          @paused_until = until_dot + DOTS_HIDDEN_AFTER_TRANSFER
        end

        # Looks at the objects whose dots come before this one.
        def catch_up(dot)
          due = (dot - @first_look).ceildiv(DOTS_PER_OBJECT)
          due = OBJECTS if due > OBJECTS
          return if due <= @looked_at

          find_lines_with_objects unless @lines_known
          look_until(due * BYTES_PER_OBJECT) if @lines_with_objects[@scanned_y]
          @looked_at = due
        end

        # The same, when OAM is about to change.
        def catch_up_before_change(dot)
          catch_up(dot)
          @lines_known = false
        end

        private

        # OAM changes once in a frame, and most lines have no object. To know which have one is much faster than to
        # look at the 40 objects in each line (docs/benchmarks.md, The drawing of whole games).
        def find_lines_with_objects
          @lines_with_objects.fill(false)
          address = 0
          while address < ObjectMemory::SIZE
            @lines_with_objects.fill(true, @object_bytes[address], @height)
            address += BYTES_PER_OBJECT
          end
          @lines_known = true
        end

        # Most objects are not in the line, so the loop calls no other method until it finds one (docs/benchmarks.md,
        # The objects).
        def look_until(last_address)
          object_bytes = @object_bytes
          scanned_y = @scanned_y
          height = @height
          address = @looked_at * BYTES_PER_OBJECT

          while address < last_address
            row = scanned_y - object_bytes[address]
            find(address, row) unless row >= height || row < 0
            address += BYTES_PER_OBJECT
          end
        end

        def find(address, row)
          keep(@object_bytes[address + X], row, address) unless @size == LIMIT || hidden?(address)
        end

        def hidden?(address)
          dot = @first_look + (address / BYTES_PER_OBJECT * DOTS_PER_OBJECT)

          (dot > @hidden_after && dot <= @hidden_until) || (dot > @paused_after && dot <= @paused_until)
        end

        # The ones that are more to the right move one place back, to make room for it.
        def keep(column, row, address)
          place = @size
          while place > 0 && @columns[place - 1] > column
            move_back(place)
            place -= 1
          end

          @columns[place] = column
          @rows[place] = row
          @addresses[place] = address
          @size += 1
        end

        def move_back(place)
          @columns[place] = @columns[place - 1]
          @rows[place] = @rows[place - 1]
          @addresses[place] = @addresses[place - 1]
        end
      end
    end
  end
end

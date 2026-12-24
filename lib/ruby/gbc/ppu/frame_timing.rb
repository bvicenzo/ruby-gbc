# frozen_string_literal: true

module Ruby
  module Gbc
    class Ppu
      # Where the PPU is in its routine: 154 lines of 456 dots, of which it draws the first 144
      # (https://gbdev.io/pandocs/Rendering.html). Nothing here moves with time: each method takes a dot of the clock,
      # and computes what a program would see in it.
      #
      # The CPU looks at the PPU only at the end of a machine cycle, so every limit is a multiple of 4 dots. They come
      # from Mooneye's `lcdon_timing-GS` and `lcdon_write_timing-GS`
      # (https://github.com/Gekkio/mooneye-test-suite/tree/main/acceptance/ppu) and from TCAGBD, 8.8 to 8.11
      # (https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf), which agree. The plan 10 has the table.
      class FrameTiming
        DOTS_PER_LINE = 456
        LINES_PER_FRAME = 154
        # The first line of VBlank.
        VISIBLE_LINES = 144
        LAST_LINE = 153
        DOTS_PER_FRAME = DOTS_PER_LINE * LINES_PER_FRAME

        # A line that is no line, and that no register can hold.
        NO_LINE = 0x100

        # Dots of a line. LY changes at its start, and what depends on it 4 dots later.
        LINE_SETTLED = 4
        # Before mode 3 is seen in STAT, the PPU already took VRAM, and let OAM go for 4 dots.
        OBJECT_SCAN_END = 80
        DRAWING_START = 84
        # The shortest mode 3 has 172 dots. Plan 14 makes it longer.
        DRAWING_END = DRAWING_START + 172
        # Dots of the last line, in which LY is 0 from `LINE_SETTLED` on.
        LAST_LINE_COMPARED_UNTIL = 8
        FIRST_LINE_COMPARED_FROM = 12

        # The modes, by the numbers that STAT gives them.
        HBLANK = 0
        VBLANK = 1
        OBJECT_SCAN = 2
        DRAWING = 3

        # `position` is where the frame is at the dot 0 of the clock, counted in dots from the start of line 0.
        def initialize(position:)
          @running = true
          @frame_start = -position
          @short_line_end = 0
        end

        def running? = @running

        # The LCD was turned on at some dot. The first line is 4 dots shorter, and has no mode 2.
        def start(dot)
          @running = true
          @frame_start = dot - LINE_SETTLED
          @short_line_end = @frame_start + DOTS_PER_LINE
        end

        def stop
          @running = false
        end

        # Dots since the start of line 0.
        def position(dot) = (dot - @frame_start) % DOTS_PER_FRAME

        # The next dot of the clock in which the frame gets to a position.
        def next_dot_at(position, after:)
          after + 1 + ((position - position(after) - 1) % DOTS_PER_FRAME)
        end

        # In the line that came right after the LCD was turned on.
        def short_line?(dot) = dot < @short_line_end

        # What LY says.
        def line(dot)
          return 0 unless @running

          position = position(dot)
          line = position / DOTS_PER_LINE
          line == LAST_LINE && position - (LAST_LINE * DOTS_PER_LINE) >= LINE_SETTLED ? 0 : line
        end

        # The line that the PPU compares with LYC: not always what LY says, and sometimes none.
        def compared_line(dot)
          position = position(dot)
          line = position / DOTS_PER_LINE
          dot_in_line = position - (line * DOTS_PER_LINE)
          return compared_line_at_the_end(dot_in_line) if line == LAST_LINE

          dot_in_line >= LINE_SETTLED || line.zero? ? line : NO_LINE
        end

        # The mode that STAT says.
        def mode(dot)
          return HBLANK unless @running

          position = position(dot)
          line = position / DOTS_PER_LINE
          dot_in_line = position - (line * DOTS_PER_LINE)
          return VBLANK if line > VISIBLE_LINES || (line == VISIBLE_LINES && dot_in_line >= LINE_SETTLED)
          return HBLANK if dot_in_line < DRAWING_START && short_line?(dot)

          mode_in_drawn_line(dot_in_line)
        end

        # OAM is taken as soon as LY changes, before STAT says so.
        def object_memory_readable?(dot)
          return true unless @running

          dot_in_line = dot_in_drawn_line(dot)
          dot_in_line >= DRAWING_END || (dot_in_line < DRAWING_START && short_line?(dot))
        end

        def object_memory_writable?(dot)
          return true unless @running

          dot_in_line = dot_in_drawn_line(dot)
          return true if dot_in_line >= DRAWING_END || dot_in_line < LINE_SETTLED
          return false if dot_in_line >= DRAWING_START

          dot_in_line >= OBJECT_SCAN_END || short_line?(dot)
        end

        def video_memory_readable?(dot)
          return true unless @running

          dot_in_line = dot_in_drawn_line(dot)
          dot_in_line < OBJECT_SCAN_END || dot_in_line >= DRAWING_END ||
            (dot_in_line < DRAWING_START && short_line?(dot))
        end

        def video_memory_writable?(dot)
          return true unless @running

          dot_in_line = dot_in_drawn_line(dot)
          dot_in_line < DRAWING_START || dot_in_line >= DRAWING_END
        end

        private

        def mode_in_drawn_line(dot_in_line)
          return HBLANK if dot_in_line < LINE_SETTLED || dot_in_line >= DRAWING_END

          dot_in_line < DRAWING_START ? OBJECT_SCAN : DRAWING
        end

        # In VBlank the PPU draws nothing, as at the end of a line.
        def dot_in_drawn_line(dot)
          position = position(dot)

          position >= VISIBLE_LINES * DOTS_PER_LINE ? DRAWING_END : position % DOTS_PER_LINE
        end

        def compared_line_at_the_end(dot_in_line)
          return 0 if dot_in_line >= FIRST_LINE_COMPARED_FROM

          dot_in_line >= LINE_SETTLED && dot_in_line < LAST_LINE_COMPARED_UNTIL ? LAST_LINE : NO_LINE
        end
      end
    end
  end
end

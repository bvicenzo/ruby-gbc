# frozen_string_literal: true

module Ruby
  module Gbc
    class Ppu
      # Where the PPU is in its routine: 154 lines of 456 dots, of which it draws the first 144
      # (https://gbdev.io/pandocs/Rendering.html). Nothing here moves with time: each method takes a dot of the clock,
      # and computes what a program would see in it. Only the end of mode 3 is not computed: the renderer says when it is
      # (plan 14).
      #
      # The CPU looks at the PPU only at the end of a machine cycle, so the other limits are multiples of 4 dots. They
      # come from Mooneye's `lcdon_timing-GS` and `lcdon_write_timing-GS`
      # (https://github.com/Gekkio/mooneye-test-suite/tree/main/acceptance/ppu) and from TCAGBD, 8.8 to 8.11
      # (https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf), which agree. Plan 10 has the table.
      class FrameTiming
        DOTS_PER_LINE = 456
        LINES_PER_FRAME = 154
        # The first line of VBlank.
        VISIBLE_LINES = 144
        LAST_LINE = 153
        DOTS_PER_FRAME = DOTS_PER_LINE * LINES_PER_FRAME

        # A line that is no line, and that no register can hold.
        NO_LINE = 0x100
        # Stands for the dot of a line that is not drawn. No line has it.
        NOT_DRAWN = DOTS_PER_LINE

        # Dots of a line. LY changes at its start, and what depends on it 4 dots later.
        LINE_SETTLED = 4
        # Before mode 3 is seen in STAT, the PPU already took VRAM, and let OAM go for 4 dots.
        OBJECT_SCAN_END = 80
        DRAWING_START = 84
        # The pixels start to leave the queue 1 dot after that. A line with no scroll, no window and no objects has 8
        # that nobody sees, and then the 160 of the screen (plan 14). No other is shorter, so nobody has to be asked
        # before it ends.
        EARLIEST_DRAWING_END = DRAWING_START + 1 + 8 + 160
        # The interrupt of mode 0 comes this long after mode 0 is seen in STAT.
        HBLANK_REQUEST_DELAY = 1
        EARLIEST_HBLANK_REQUEST = EARLIEST_DRAWING_END + HBLANK_REQUEST_DELAY
        # Dots of the last line, in which LY is 0 from `LINE_SETTLED` on.
        LAST_LINE_COMPARED_UNTIL = 8
        FIRST_LINE_COMPARED_FROM = 12

        # The modes, by the numbers that STAT gives them.
        HBLANK = 0
        VBLANK = 1
        OBJECT_SCAN = 2
        DRAWING = 3

        # `position` is where the frame is at the dot 0 of the clock, counted in dots from the start of line 0.
        # `renderer` says when each line is drawn.
        def initialize(position:, renderer:)
          @renderer = renderer
          @running = true
          @frame_start = -position
          @short_line_end = 0
        end

        # Another renderer says it from now on.
        attr_writer :renderer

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

          mode_in_drawn_line(dot, dot_in_line)
        end

        # Whether the interrupt of mode 0 was already requested in the line of this dot, which is one that is drawn.
        def hblank_requested?(dot, dot_in_line)
          line_drawn?(dot - HBLANK_REQUEST_DELAY, dot_in_line - HBLANK_REQUEST_DELAY)
        end

        # The next dot in which mode 0 may request its interrupt. The line may turn out to be longer, and then there is
        # another after it.
        def next_hblank_request(dot)
          position = position(dot)
          line = position / DOTS_PER_LINE
          dot_in_line = position - (line * DOTS_PER_LINE)
          if line < VISIBLE_LINES && dot_in_line >= EARLIEST_HBLANK_REQUEST
            return next_guess(dot, dot - dot_in_line) unless hblank_requested?(dot, dot_in_line)

            line += 1
          end
          line = 0 if line >= VISIBLE_LINES

          next_dot_at((line * DOTS_PER_LINE) + EARLIEST_HBLANK_REQUEST, after: dot)
        end

        # OAM is taken as soon as LY changes, before STAT says so.
        def object_memory_readable?(dot)
          return true unless @running

          dot_in_line = dot_in_drawn_line(dot)
          line_drawn?(dot, dot_in_line) || (dot_in_line < DRAWING_START && short_line?(dot))
        end

        def object_memory_writable?(dot)
          return true unless @running

          dot_in_line = dot_in_drawn_line(dot)
          return true if dot_in_line < LINE_SETTLED || line_drawn?(dot, dot_in_line)
          return false if dot_in_line >= DRAWING_START

          dot_in_line >= OBJECT_SCAN_END || short_line?(dot)
        end

        def video_memory_readable?(dot)
          return true unless @running

          dot_in_line = dot_in_drawn_line(dot)
          dot_in_line < OBJECT_SCAN_END || line_drawn?(dot, dot_in_line) ||
            (dot_in_line < DRAWING_START && short_line?(dot))
        end

        def video_memory_writable?(dot)
          return true unless @running

          dot_in_line = dot_in_drawn_line(dot)
          dot_in_line < DRAWING_START || line_drawn?(dot, dot_in_line)
        end

        private

        # When the line that is being drawn can end, as far as the renderer knows.
        def next_guess(dot, line_start)
          [@renderer.earliest_line_end(line_start) + HBLANK_REQUEST_DELAY, dot + 1].max
        end

        # Asking the renderer makes it draw, so it is done only near the end of a line. In VBlank there is no line.
        def line_drawn?(dot, dot_in_line)
          return true if dot_in_line == NOT_DRAWN

          dot_in_line >= EARLIEST_DRAWING_END && @renderer.line_drawn?(dot - dot_in_line, dot)
        end

        def mode_in_drawn_line(dot, dot_in_line)
          return HBLANK if dot_in_line < LINE_SETTLED || line_drawn?(dot, dot_in_line)

          dot_in_line < DRAWING_START ? OBJECT_SCAN : DRAWING
        end

        # Or `NOT_DRAWN`, in VBlank.
        def dot_in_drawn_line(dot)
          position = position(dot)

          position >= VISIBLE_LINES * DOTS_PER_LINE ? NOT_DRAWN : position % DOTS_PER_LINE
        end

        def compared_line_at_the_end(dot_in_line)
          return 0 if dot_in_line >= FIRST_LINE_COMPARED_FROM

          dot_in_line >= LINE_SETTLED && dot_in_line < LAST_LINE_COMPARED_UNTIL ? LAST_LINE : NO_LINE
        end
      end
    end
  end
end

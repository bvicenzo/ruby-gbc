# frozen_string_literal: true

module Ruby
  module Gbc
    class Ppu
      # The register STAT, and the interrupt that it controls (https://gbdev.io/pandocs/STAT.html).
      #
      # Four things can ask for the interrupt: the modes 0, 1 and 2, and the line of LYC. They share one wire, which is
      # high while any of those selected in STAT holds, and the interrupt is requested when the wire goes from low to
      # high (https://gbdev.io/pandocs/Interrupt_Sources.html#int-48--stat-interrupt). What the wire is depends only on
      # the position in the frame, on the registers and on whether the line is drawn, so nothing is done at each dot: at a
      # `deadline`, when a selected source starts to hold, or may start, we look whether the wire was low just before.
      #
      # Where it does not follow the modes that STAT says, the source is SameBoy
      # (https://github.com/LIJI32/SameBoy/blob/master/Core/display.c), with TCAGBD, 8.9 to 8.11.
      class StatInterrupt
        # The bits of STAT that select the sources.
        HBLANK_SOURCE = Bits::BIT_3
        VBLANK_SOURCE = Bits::BIT_4
        OBJECT_SCAN_SOURCE = Bits::BIT_5
        LINE_SOURCE = Bits::BIT_6
        SOURCES_MASK = HBLANK_SOURCE | VBLANK_SOURCE | OBJECT_SCAN_SOURCE | LINE_SOURCE
        # The other bits: LY is LYC, and one that always reads 1.
        SAME_LINE = Bits::BIT_2
        UNUSED_BIT = Bits::BIT_7

        # Here a position is that of the PPU itself, whose line starts 3 dots before a program can see the new LY. So the
        # sources start at different moments of a machine cycle, and a CPU at rest, which looks at the interrupts in the
        # middle of it, can tell them apart. The dots started from those of SameBoy, and were settled by GBMicrotest's ROMs
        # `int_*_halt`, `int_*_nops` and `line_144_oam_int`, and by Gambatte's `lycEnable`, `m1` and `miscmstatirq`.
        DOTS_AHEAD = 3

        # Dots of a line in which a source starts to hold.
        OBJECT_SCAN_START = 3
        OBJECT_SCAN_START_IN_FIRST_LINE = 4
        # The start of VBlank also counts as a mode 2, and before VBlank itself.
        OBJECT_SCAN_START_IN_VBLANK = 2
        VBLANK_START = 5
        SAME_LINE_START = 4
        # The line 0 starts to be compared with LYC in the line before.
        FIRST_LINE_START_IN_LAST_LINE = 12

        # Mode 2 only holds for a moment, and not while STAT says it. In most lines it is over here.
        OBJECT_SCAN_PULSE_END = 4

        VBLANK_POSITION = (FrameTiming::VISIBLE_LINES * FrameTiming::DOTS_PER_LINE) + VBLANK_START
        VBLANK_OBJECT_SCAN_POSITION =
          (FrameTiming::VISIBLE_LINES * FrameTiming::DOTS_PER_LINE) + OBJECT_SCAN_START_IN_VBLANK
        LAST_LINE_POSITION = FrameTiming::LAST_LINE * FrameTiming::DOTS_PER_LINE

        # The dot in which a source will start to hold, for whoever has to be interrupted in time.
        attr_reader :deadline

        # The value of LYC.
        attr_reader :compared_line

        def initialize(timing:, interrupts:)
          @timing = timing
          @interrupts = interrupts
          @sources = 0
          @compared_line = 0
          @deadline = NEVER
          # Whether the deadline is there only for mode 0.
          @only_hblank_expected = false
          # The last write to LYC while nothing was compared: when, and what the wire still compares with in that dot.
          @unnoticed_at = NEVER
          @line_still_compared = 0
          # The bit of STAT that says so. It stays as it was while the LCD is off.
          @same_line_when_stopped = false
          # So does the part of the wire that comes from it: the source of LYC, or nothing.
          @source_when_stopped = 0
        end

        def read(dot)
          same_line = @timing.running? ? @timing.compared_line(dot) == @compared_line : @same_line_when_stopped

          UNUSED_BIT | @sources | (same_line ? SAME_LINE : 0) | @timing.mode(dot) # glossary: bits-on
        end

        # On the first model any write selects every source for a moment, so it can request the interrupt whatever the
        # value is (https://gbdev.io/pandocs/STAT.html#spurious-stat-interrupts). A write comes just before what the PPU
        # does in the same dot: when a line starts, it still finds mode 0.
        def write(dot, value)
          request if !high?(dot - 1) && holding_sources(dot - 1) != 0
          @sources = value & SOURCES_MASK # glossary: keep-bits
          find_deadline(dot)
        end

        # A write to LYC. While nothing is compared, the wire does not notice it.
        def compare_with(dot, line)
          was_high = high?(dot)
          if @timing.compared_line(dot) == FrameTiming::NO_LINE
            @line_still_compared = @compared_line
            @unnoticed_at = dot
          end
          @compared_line = line
          request if !was_high && high?(dot)
          find_deadline(dot)
        end

        # Called just before the PPU stops. The bit of LYC and its part of the wire stay as they are. They differ in the
        # moment in which nothing is compared.
        def lcd_stopped(dot)
          @source_when_stopped = holding_sources(dot) & LINE_SOURCE # glossary: keep-bits
          @same_line_when_stopped = @timing.compared_line(dot) == @compared_line
          @deadline = NEVER
        end

        # Called just after the PPU starts.
        def lcd_started(dot)
          was_high = (@sources & @source_when_stopped) != 0 # glossary: flag-set
          request if !was_high && high?(dot)
          find_deadline(dot)
        end

        def catch_up(dot)
          while dot >= @deadline
            request if source_starts?(@deadline)
            find_deadline(@deadline)
          end
        end

        private

        def request = @interrupts.request(InterruptController::STAT)

        # The dot of mode 0 is the first in which the line can end, and it may not have ended. The others always come,
        # but in the line 0 mode 2 is only an instant, which `high?` does not see.
        def source_starts?(dot)
          return false if high?(dot - 1)

          !@only_hblank_expected || high?(dot)
        end

        def high?(dot)
          (@sources & holding_sources(dot)) != 0 # glossary: flag-set
        end

        # Which of the four hold, whether or not they are selected.
        def holding_sources(dot)
          return @source_when_stopped unless @timing.running?

          position = @timing.position(dot + DOTS_AHEAD)
          line = position / FrameTiming::DOTS_PER_LINE
          dot_in_line = position - (line * FrameTiming::DOTS_PER_LINE)
          mode_source = mode_source(dot, line, dot_in_line)

          compared_with = dot == @unnoticed_at ? @line_still_compared : @compared_line
          return mode_source unless line_on_the_wire(line, dot_in_line) == compared_with

          mode_source | LINE_SOURCE # glossary: bits-on
        end

        # `dot` is that of the clock, and `dot_in_line` that of the PPU itself.
        def mode_source(dot, line, dot_in_line)
          return source_in_vblank(line, dot_in_line) if line >= FrameTiming::VISIBLE_LINES
          return HBLANK_SOURCE if dot_in_line >= DOTS_AHEAD && @timing.hblank_requested?(dot, dot_in_line - DOTS_AHEAD)
          return 0 if dot_in_line >= OBJECT_SCAN_PULSE_END
          # Until the change, the mode of the line before still holds. In line 0 mode 2 is only an instant, right at the
          # end of mode 1: it requests its interrupt, and nobody can find the wire high because of it.
          return VBLANK_SOURCE if line.zero?

          dot_in_line >= OBJECT_SCAN_START ? OBJECT_SCAN_SOURCE : HBLANK_SOURCE
        end

        def source_in_vblank(line, dot_in_line)
          return VBLANK_SOURCE if line > FrameTiming::VISIBLE_LINES || dot_in_line >= VBLANK_START

          dot_in_line >= OBJECT_SCAN_START_IN_VBLANK ? HBLANK_SOURCE | OBJECT_SCAN_SOURCE : HBLANK_SOURCE
        end

        # While nothing is compared, the wire keeps what the last comparison said.
        def line_on_the_wire(line, dot_in_line)
          return line - 1 if dot_in_line < SAME_LINE_START && line.positive?

          line == FrameTiming::LAST_LINE && dot_in_line >= FIRST_LINE_START_IN_LAST_LINE ? 0 : line
        end

        # Looks for the nearest start of a selected source, after the dot.
        def find_deadline(dot)
          return @deadline = NEVER if @sources.zero? || !@timing.running?

          own_dot = dot + DOTS_AHEAD
          hblank = next_hblank(dot)
          start = [next_vblank(own_dot), next_object_scan(own_dot), next_same_line(own_dot)].min
          others = start == NEVER ? NEVER : start - DOTS_AHEAD
          @only_hblank_expected = hblank < others
          @deadline = [hblank, others].min
        end

        def next_hblank(dot)
          return NEVER if (@sources & HBLANK_SOURCE).zero? # glossary: flag-clear

          @timing.next_hblank_request(dot)
        end

        def next_vblank(dot)
          return NEVER if (@sources & VBLANK_SOURCE).zero? # glossary: flag-clear

          @timing.next_dot_at(VBLANK_POSITION, after: dot)
        end

        def next_object_scan(dot)
          return NEVER if (@sources & OBJECT_SCAN_SOURCE).zero? # glossary: flag-clear

          @timing.next_dot_at(object_scan_position_after(@timing.position(dot)), after: dot)
        end

        def object_scan_position_after(position)
          line = position / FrameTiming::DOTS_PER_LINE
          start = object_scan_position(line)

          start > position ? start : object_scan_position(line + 1)
        end

        # Where mode 2 starts to hold in a line. For a line of VBlank after the first, that is in the next frame.
        def object_scan_position(line)
          return OBJECT_SCAN_START_IN_FIRST_LINE if line.zero? || line > FrameTiming::VISIBLE_LINES
          return VBLANK_OBJECT_SCAN_POSITION if line == FrameTiming::VISIBLE_LINES

          (line * FrameTiming::DOTS_PER_LINE) + OBJECT_SCAN_START
        end

        def next_same_line(dot)
          return NEVER if (@sources & LINE_SOURCE).zero? # glossary: flag-clear
          return NEVER if @compared_line > FrameTiming::LAST_LINE

          @timing.next_dot_at(same_line_position, after: dot)
        end

        def same_line_position
          return LAST_LINE_POSITION + FIRST_LINE_START_IN_LAST_LINE if @compared_line.zero?

          (@compared_line * FrameTiming::DOTS_PER_LINE) + SAME_LINE_START
        end
      end
    end
  end
end

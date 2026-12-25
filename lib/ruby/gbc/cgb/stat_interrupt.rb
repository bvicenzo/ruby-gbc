# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # The register STAT and its interrupt, in both modes of the Color. What differs from the DMG is what a write does,
      # and when. No document has it. The dots are those with which Gambatte's `lycEnable`, `m0enable`, `m1`, `m2enable`
      # and `miscmstatirq` pass, all but a few (https://github.com/pokemon-speedrunning/gambatte-core,
      # plans/26-cgb-palettes-and-attributes.md, decision 4).
      class StatInterrupt < Ppu::StatInterrupt
        # In dots after the one in which the CPU ends the write.
        DOTS_UNTIL_SOURCES_CHANGE = 2
        DOTS_UNTIL_LINE_CHANGES = 5
        # At double speed (plans/28-double-speed.md, decision 6, and plans/29-vram-dma.md, decision 7).
        DOTS_UNTIL_SOURCES_CHANGE_AT_DOUBLE_SPEED = 0
        DOTS_UNTIL_LINE_CHANGES_AT_DOUBLE_SPEED = 1

        # The source of LYC starts to hold this long after that of the DMG, and until then nothing is compared. Only a CPU
        # that is out of step with the PPU can tell: Gambatte's `lcd_offset` judges it (plans/29-vram-dma.md, decision 7).
        DOTS_WITH_NO_LINE = 1

        def initialize(timing:, interrupts:)
          super
          # The last dot in which a write to LYC was going to request the interrupt.
          @known_start = NEVER
          speed_changed(double: false)
        end

        def speed_changed(double:)
          @dots_until_sources_change = double ? DOTS_UNTIL_SOURCES_CHANGE_AT_DOUBLE_SPEED : DOTS_UNTIL_SOURCES_CHANGE
          @dots_until_line_changes = double ? DOTS_UNTIL_LINE_CHANGES_AT_DOUBLE_SPEED : DOTS_UNTIL_LINE_CHANGES
        end

        # Here a write selects no source by mistake (https://gbdev.io/pandocs/STAT.html#spurious-stat-interrupts). The
        # source of mode 2 is not like the others: it goes off at once, and when it goes on, the mode 2 that starts
        # before the value counts still requests its interrupt.
        def write(dot, value)
          object_scan_goes_on = (value & ~@sources & OBJECT_SCAN_SOURCE) != 0 # glossary: flag-set
          turn_object_scan_off(dot) if (@sources & ~value & OBJECT_SCAN_SOURCE) != 0 # glossary: flag-set

          changes_at = dot + @dots_until_sources_change
          catch_up(changes_at)
          was_high = high?(changes_at)
          @sources = value & SOURCES_MASK # glossary: keep-bits
          object_scan_starts = object_scan_goes_on && object_scan_between?(dot, changes_at)
          request if !was_high && (object_scan_starts || high?(changes_at))
          find_deadline(changes_at)
        end

        # The new value is on the wire a dot after it changes. That comes after the next look of the CPU at the
        # interrupts, so what starts right then is not requested here: it is the next deadline.
        def compare_with(dot, line)
          changes_at = dot + @dots_until_line_changes
          catch_up(changes_at - 1)
          starts_anyway = changes_at == @deadline && source_starts?(changes_at)
          was_high = high?(changes_at - 1) || high?(changes_at)
          last_line = @compared_line
          @compared_line = line
          starts = starts_anyway || (!was_high && high?(changes_at))
          @unnoticed_at = changes_at
          @line_still_compared = last_line
          find_deadline(changes_at)
          @deadline = @known_start = changes_at if starts
        end

        private

        # Mode 2 holds until the line is compared.
        def mode_source(dot, line, dot_in_line)
          object_scan_goes_on = dot_in_line == OBJECT_SCAN_PULSE_END && line.between?(1, FrameTiming::VISIBLE_LINES - 1)

          object_scan_goes_on ? OBJECT_SCAN_SOURCE : super
        end

        def line_on_the_wire(line, dot_in_line)
          return FrameTiming::NO_LINE if dot_in_line == SAME_LINE_START && line.positive?
          return FrameTiming::NO_LINE if dot_in_line == FIRST_LINE_START_IN_LAST_LINE && line == FrameTiming::LAST_LINE

          super
        end

        def same_line_position = super + DOTS_WITH_NO_LINE

        def source_starts?(dot) = dot == @known_start || super

        def turn_object_scan_off(dot)
          @sources &= ~OBJECT_SCAN_SOURCE # glossary: bits-off
          find_deadline(dot)
        end

        # Whether a mode 2 starts in one of these dots, both included.
        def object_scan_between?(first_dot, last_dot)
          return false unless @timing.running?

          next_object_scan(first_dot - 1 + DOTS_AHEAD) - DOTS_AHEAD <= last_dot
        end
      end
    end
  end
end

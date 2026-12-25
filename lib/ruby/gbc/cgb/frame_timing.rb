# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # Where the PPU is in its routine, as on the DMG, but with other moments in which the CPU sees each thing change.
      # On the DMG the CPU only looks at multiples of 4 dots. Here it may look at any dot, because a change of speed puts
      # it out of step with the PPU, and so each moment is a dot.
      #
      # No document has them. They are those of Gambatte (`getStat`, `getLyReg`, `vramReadable` and the others like it in
      # https://github.com/pokemon-speedrunning/gambatte-core/blob/master/libgambatte/src/video.cpp), counted from the
      # start of our lines, and its ROMs judge them (plans/28-double-speed.md, decision 6).
      class FrameTiming < Ppu::FrameTiming
        # What does not depend on the speed, in dots of a line.
        VBLANK_SEEN_FROM = 2
        OBJECT_SCAN_SEEN_FROM = 1
        DRAWING_SEEN_FROM = 81
        # In the first line after the LCD goes on, which has no mode 2.
        DRAWING_SEEN_FROM_IN_FIRST_LINE = 84
        COMPARED_FROM = 2
        FIRST_LINE_COMPARED_FROM = 10

        # What depends on the speed: the dots of a line in which something changes for the CPU, unless it is said.
        # `next_line_shows` is when LY starts to change, `last_line_shows_until` when it goes from 153 to 0, and
        # `last_line_compared_until` when LYC is no longer compared with the 153. Until `line_before_compared_until` it is
        # still compared with the line before. `mode_before_object_scan` is what STAT says at the start of the line 0.
        #
        # The `*_lock` are the dots in which the PPU takes a memory, and the `first_*_lock` those of the first line after
        # the LCD goes on. `drawing_end_delay` and `palettes_free_delay` are how long after the end of mode 3 the CPU sees
        # it, and gets the palettes back.
        Moments = Data.define(
          :next_line_shows,
          :last_line_shows_until,
          :line_before_compared_until,
          :last_line_compared_until,
          :mode_before_object_scan,
          :object_memory_read_lock,
          :first_object_memory_read_lock,
          :object_memory_write_lock,
          :first_object_memory_write_lock,
          :video_memory_lock,
          :first_video_memory_lock,
          :palettes_lock,
          :first_palettes_lock,
          :drawing_end_delay,
          :palettes_free_delay
        )
        AT_NORMAL_SPEED = Moments.new(
          next_line_shows: 454,
          last_line_shows_until: 4,
          line_before_compared_until: 0,
          last_line_compared_until: 8,
          mode_before_object_scan: HBLANK,
          object_memory_read_lock: 0,
          first_object_memory_read_lock: 81,
          object_memory_write_lock: 0,
          first_object_memory_write_lock: 81,
          video_memory_lock: 83,
          first_video_memory_lock: 85,
          palettes_lock: 84,
          first_palettes_lock: 85,
          drawing_end_delay: 0,
          palettes_free_delay: 4
        )
        AT_DOUBLE_SPEED = Moments.new(
          next_line_shows: 455,
          last_line_shows_until: 5,
          line_before_compared_until: 1,
          last_line_compared_until: 9,
          mode_before_object_scan: VBLANK,
          object_memory_read_lock: 1,
          first_object_memory_read_lock: 83,
          object_memory_write_lock: 0,
          first_object_memory_write_lock: 82,
          video_memory_lock: 82,
          first_video_memory_lock: 84,
          palettes_lock: 83,
          first_palettes_lock: 85,
          drawing_end_delay: 1,
          palettes_free_delay: 3
        )

        # Is told when the LCD goes on and off, because it counts the lines to know when to copy.
        attr_writer :video_dma

        def initialize(...)
          super
          @video_dma = Cpu::NoVideoDma.new
          speed_changed(double: false)
        end

        def start(dot)
          super
          @video_dma.lcd_started(dot)
        end

        def stop
          super
          @video_dma.lcd_stopped
        end

        def speed_changed(double:)
          @moments = double ? AT_DOUBLE_SPEED : AT_NORMAL_SPEED
        end

        # In the dot in which LY changes, a bit that has to go on is not on yet, and one that has to go off is off.
        def line(dot)
          return 0 unless @running

          position = position(dot)
          line = position / DOTS_PER_LINE
          dot_in_line = position - (line * DOTS_PER_LINE)
          return dot_in_line < @moments.last_line_shows_until ? LAST_LINE : 0 if line == LAST_LINE
          return line if dot_in_line < @moments.next_line_shows

          dot_in_line == @moments.next_line_shows ? line & (line + 1) : line + 1 # glossary: bitwise-logic
        end

        def compared_line(dot)
          position = position(dot)
          line = position / DOTS_PER_LINE
          dot_in_line = position - (line * DOTS_PER_LINE)
          return compared_line_at_the_end(dot_in_line) if line == LAST_LINE && dot_in_line >= COMPARED_FROM
          return line if dot_in_line >= COMPARED_FROM || line.zero?

          dot_in_line < @moments.line_before_compared_until ? line - 1 : NO_LINE
        end

        def mode(dot)
          return HBLANK unless @running

          position = position(dot)
          line = position / DOTS_PER_LINE
          dot_in_line = position - (line * DOTS_PER_LINE)
          return mode_in_vblank(line, dot_in_line) if line >= VISIBLE_LINES
          return mode_in_first_line(dot, dot_in_line) if short_line?(dot)
          return line.zero? ? @moments.mode_before_object_scan : HBLANK if dot_in_line < OBJECT_SCAN_SEEN_FROM

          dot_in_line < DRAWING_SEEN_FROM ? OBJECT_SCAN : mode_from_drawing_on(dot, dot_in_line)
        end

        def object_memory_readable?(dot)
          free?(dot, @moments.object_memory_read_lock, @moments.first_object_memory_read_lock)
        end

        def object_memory_writable?(dot)
          free?(dot, @moments.object_memory_write_lock, @moments.first_object_memory_write_lock)
        end

        def video_memory_readable?(dot) = free?(dot, @moments.video_memory_lock, @moments.first_video_memory_lock)

        def video_memory_writable?(dot) = video_memory_readable?(dot)

        # Whether the CPU reaches the memory of the palettes
        # (https://gbdev.io/pandocs/Palettes.html#lcd-color-palettes-cgb-only).
        def palettes_accessible?(dot)
          free?(dot, @moments.palettes_lock, @moments.first_palettes_lock, @moments.palettes_free_delay)
        end

        private

        # The PPU has a memory from its lock on, until some dots after the end of mode 3.
        def free?(dot, lock, first_lock, free_delay = @moments.drawing_end_delay)
          return true unless @running

          dot_in_line = dot_in_drawn_line(dot)
          return true if dot_in_line == NOT_DRAWN || dot_in_line < (short_line?(dot) ? first_lock : lock)

          line_drawn?(dot - free_delay, dot_in_line - free_delay)
        end

        def mode_in_vblank(line, dot_in_line)
          line == VISIBLE_LINES && dot_in_line < VBLANK_SEEN_FROM ? HBLANK : VBLANK
        end

        def mode_in_first_line(dot, dot_in_line)
          dot_in_line < DRAWING_SEEN_FROM_IN_FIRST_LINE ? HBLANK : mode_from_drawing_on(dot, dot_in_line)
        end

        def mode_from_drawing_on(dot, dot_in_line)
          delay = @moments.drawing_end_delay

          line_drawn?(dot - delay, dot_in_line - delay) ? HBLANK : DRAWING
        end

        def compared_line_at_the_end(dot_in_line)
          return 0 if dot_in_line >= FIRST_LINE_COMPARED_FROM

          dot_in_line < @moments.last_line_compared_until ? LAST_LINE : NO_LINE
        end
      end
    end
  end
end

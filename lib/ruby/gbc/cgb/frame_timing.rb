# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # Where the PPU is in its routine, as on the DMG, but with other moments in which it has the memories. No document
      # has them. They are those with which Gambatte's `vram_m3`, `oam_access`, `cgbpal_m3` and `enable_display` pass
      # (https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests).
      class FrameTiming < Ppu::FrameTiming
        # In the first line after the LCD goes on, the PPU takes video RAM and the palettes this long after mode 3
        # starts.
        FIRST_LINE_LOCK_DELAY = 4
        # The palettes are free this long after mode 3 ends.
        PALETTES_FREE_DELAY = 4

        # The PPU takes the memory when mode 3 starts, and not 4 dots before.
        def video_memory_readable?(dot)
          return true unless @running

          dot_in_line = dot_in_drawn_line(dot)
          dot_in_line < lock_start(dot) || line_drawn?(dot, dot_in_line)
        end

        def video_memory_writable?(dot) = video_memory_readable?(dot)

        # The PPU does not let OAM go between modes 2 and 3, and has it as soon as LY changes.
        def object_memory_writable?(dot) = object_memory_readable?(dot)

        # Whether the CPU reaches the memory of the palettes
        # (https://gbdev.io/pandocs/Palettes.html#lcd-color-palettes-cgb-only).
        def palettes_accessible?(dot)
          return true unless @running

          dot_in_line = dot_in_drawn_line(dot)
          return true if dot_in_line == NOT_DRAWN || dot_in_line < lock_start(dot)

          line_drawn?(dot - PALETTES_FREE_DELAY, dot_in_line - PALETTES_FREE_DELAY)
        end

        private

        def lock_start(dot) = short_line?(dot) ? DRAWING_START + FIRST_LINE_LOCK_DELAY : DRAWING_START
      end
    end
  end
end

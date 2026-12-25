# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # The picture while the CPU changes its speed. The PPU goes on, but who has each of its memories stays as it was
      # (https://gbdev.io/pandocs/CGB_Registers.html#ff4d--spd-cgb-mode-only-prepare-speed-switch). In modes 0 and 1 the
      # CPU has them all, so the PPU draws black pixels. In mode 2 the CPU has video RAM and the colours, but the PPU
      # reaches them, and only misses the objects. In mode 3 the PPU has everything.
      class PausedPicture
        def initialize(timing:, renderer:)
          @timing = timing
          @renderer = renderer
          @paused_at = 0
          @mode = Ppu::FrameTiming::DRAWING
        end

        def pause(dot, until_dot)
          @paused_at = dot
          @mode = @timing.mode(dot)
          case @mode
          when Ppu::FrameTiming::HBLANK, Ppu::FrameTiming::VBLANK then @renderer.hide_colours(dot)
          when Ppu::FrameTiming::OBJECT_SCAN then hide_objects(dot, until_dot)
          end
        end

        # The CPU runs again, perhaps before the pause was going to end.
        def go_on(dot)
          case @mode
          when Ppu::FrameTiming::HBLANK, Ppu::FrameTiming::VBLANK then @renderer.show_colours(dot)
          when Ppu::FrameTiming::OBJECT_SCAN then hide_objects(dot, dot)
          end
        end

        private

        def hide_objects(dot, until_dot)
          @renderer.catch_up_with_search(dot)
          @renderer.hide_objects_in_pause(@paused_at, until_dot)
        end
      end
    end
  end
end

# frozen_string_literal: true

module Ruby
  module Gbc
    class Cpu
      # What the CPU finds in a console with no DMA to video RAM. It answers what the CPU, the console and the timing of
      # the picture ask a `Cgb::VideoDma` that has nothing to copy.
      class NoVideoDma
        def requested? = false

        def waiting? = false

        def cpu_rests(_dot); end

        def cpu_wakes(_dot); end

        def lcd_started(_dot); end

        def lcd_stopped; end
      end
    end
  end
end

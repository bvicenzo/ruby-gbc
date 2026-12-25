# frozen_string_literal: true

module Ruby
  module Gbc
    class Cpu
      # What the CPU finds in a console with no DMA to video RAM. It answers what the CPU and the console ask a
      # `Cgb::VideoDma` that has nothing to copy.
      class NoVideoDma
        def requested? = false

        def waiting? = false

        def cpu_rests(_dot); end

        def cpu_wakes(_dot); end
      end
    end
  end
end

# frozen_string_literal: true

module Ruby
  module Gbc
    class Cpu
      # What `STOP` finds in a console whose CPU has only one speed. It answers what the CPU asks a
      # `Cgb::SpeedSwitch` before a change, and no change ever comes.
      class NoSpeedSwitch
        def armed? = false

        def pause_over? = false

        def end_pause; end
      end
    end
  end
end

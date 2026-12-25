# frozen_string_literal: true

module Ruby
  module Gbc
    class Cpu
      # What `STOP` finds in a console whose CPU has only one speed. `Cgb::SpeedSwitch` answers the same names.
      class NoSpeedSwitch
        def armed? = false

        def pause_over? = false

        def end_pause; end
      end
    end
  end
end

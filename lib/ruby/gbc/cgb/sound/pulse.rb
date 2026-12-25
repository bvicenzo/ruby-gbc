# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      module Sound
        # The second channel of the Color.
        class Pulse < Apu::Pulse
          include PulseClock
          include LostLength
        end
      end
    end
  end
end

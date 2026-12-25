# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      module Sound
        # The first channel of the Color.
        class SweptPulse < Apu::SweptPulse
          include PulseClock
          include LostLength

          private

          def new_sweep = Sweep.new(sequencer: @sequencer)
        end
      end
    end
  end
end

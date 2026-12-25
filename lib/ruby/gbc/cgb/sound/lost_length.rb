# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      module Sound
        # The length of a channel needs power, as everything else does. On the DMG it does not
        # (https://gbdev.io/pandocs/Audio_Registers.html, the note about the power of the APU).
        module LostLength
          def load_length(_value); end

          def turn_off_power(dot)
            super
            @length.empty
          end
        end
      end
    end
  end
end

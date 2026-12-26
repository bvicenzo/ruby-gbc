# frozen_string_literal: true

require_relative 'screens'

module Ruby
  module Gbc
    module Frontends
      # The buttons that were held when a menu closed, which a game should not see until they are let go. All are as the
      # number that `Console#buttons=` takes. The directions do go through: they choose nothing in a menu, and held
      # through the logo they choose the colours of a game of the original (README, The logo).
      class HeldOver
        def initialize(buttons)
          @buttons = Bits.replace_bits(buttons, Screens::ButtonPresses::DIRECTIONS, 0)
        end

        # Those that are held, without the ones that have been since then.
        def filter(held)
          @buttons = Bits.keep_bits(@buttons, held)

          held - @buttons
        end
      end
    end
  end
end

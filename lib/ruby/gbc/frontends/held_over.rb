# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      # The buttons that were held when a menu closed, which a game should not see until they are let go. All are as the
      # number that `Console#buttons=` takes.
      class HeldOver
        def initialize(buttons)
          @buttons = buttons
        end

        # Those that are held, without the ones that have been since then.
        def filter(held)
          @buttons &= held

          held - @buttons
        end
      end
    end
  end
end

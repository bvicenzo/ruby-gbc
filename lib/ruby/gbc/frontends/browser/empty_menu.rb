# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Browser
        # Stands in the place of Menu when the folder has no games.
        class EmptyMenu
          attr_reader :picture

          def initialize(folder)
            @picture = Screen.new.empty(folder)
          end

          def choice(_buttons) = nil

          def look_again = nil
        end
      end
    end
  end
end

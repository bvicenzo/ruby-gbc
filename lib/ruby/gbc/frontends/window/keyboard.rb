# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      class Window
        # The keyboard, as a device of Frontends::Controls. raylib looks at the keys once a frame.
        class Keyboard
          def self.names = InputNames.keys.keys

          def initialize
            @numbers = InputNames.keys
          end

          def held?(name) = ::Raylib.IsKeyDown(@numbers.fetch(name))

          def pressed?(name) = ::Raylib.IsKeyPressed(@numbers.fetch(name))
        end
      end
    end
  end
end

# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      class Window
        # The names that raylib has for keys and for gamepad buttons, in small letters and with no prefix, with the number
        # of each: its `KEY_SPACE` is `space` here (https://www.raylib.com/cheatsheet/cheatsheet.html). They need the gem,
        # and not the library open.
        module InputNames
          KEY = /\AKEY_(?!NULL\z)/
          GAMEPAD_BUTTON = /\AGAMEPAD_BUTTON_(?!UNKNOWN\z)/

          # Raises NotAvailable, as the other one does.
          def self.keys = @keys ||= numbers(KEY)

          def self.gamepad_buttons = @gamepad_buttons ||= numbers(GAMEPAD_BUTTON)

          def self.numbers(prefix)
            Library.load_gem

            ::Raylib
              .constants
              .grep(prefix)
              .to_h { |constant| [constant.to_s.sub(prefix, '').downcase, ::Raylib.const_get(constant)] }
          end
          private_class_method :numbers
        end
      end
    end
  end
end

# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      class Window
        # The names that raylib has for keys and for gamepad buttons, in small letters and with no prefix, with the
        # number of each: its `KEY_SPACE` is `space` here
        # (https://github.com/raysan5/raylib/blob/e9ada7551588220bfa2ad18e85a48e162b897138/src/raylib.h, KeyboardKey and
        # GamepadButton). They need the gem, and not the library open.
        module InputNames
          # The last ones are the keys of a telephone, which never come from a computer.
          KEY = /\AKEY_(?!(?:NULL|BACK|MENU|VOLUME_UP|VOLUME_DOWN)\z)/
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

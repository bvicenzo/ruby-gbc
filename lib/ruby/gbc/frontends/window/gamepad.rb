# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      class Window
        # All the gamepads that are connected, as one device of Frontends::Controls. They may come and go while a game
        # runs: raylib notices, and one that is not there holds nothing. Other things may look like a gamepad to the
        # system, such as the receiver of a mouse, and take the first number, so all numbers are asked. The left stick
        # is four more buttons.
        class Gamepad
          # raylib's numbers for them
          # (https://github.com/raysan5/raylib/blob/e9ada7551588220bfa2ad18e85a48e162b897138/src/config.h,
          # MAX_GAMEPADS).
          NUMBERS = (0..3)

          # The axis of raylib, and the side of it. Left and up are the negative ones
          # (https://www.glfw.org/docs/latest/input_guide.html#gamepad).
          STICK = {
            'left_stick_left' => [:GAMEPAD_AXIS_LEFT_X, -1],
            'left_stick_right' => [:GAMEPAD_AXIS_LEFT_X, 1],
            'left_stick_up' => [:GAMEPAD_AXIS_LEFT_Y, -1],
            'left_stick_down' => [:GAMEPAD_AXIS_LEFT_Y, 1]
          }.freeze

          # How far from the middle the stick has to be, of 1.0, which is all the way. Few of them rest at 0.0. The
          # number is our choice.
          DEAD_ZONE = 0.5

          def self.names = InputNames.gamepad_buttons.keys + STICK.keys

          # Teaches raylib gamepads that it does not know (Config#gamepad_mappings). Its answer says nothing of what it
          # could not read. The window has to be open.
          def self.learn(mappings) = ::Raylib.SetGamepadMappings(mappings)

          def initialize
            @numbers_of_buttons = InputNames.gamepad_buttons
            @sides_held = Hash.new(false)
          end

          def held?(name) = connected.any? { |gamepad| held_on?(gamepad, name) }

          # raylib does not say it of a stick, so this remembers how each side was when somebody asked. While there is
          # no gamepad it remembers what was before, so a stick that comes back as it went is not pressed again.
          def pressed?(name)
            gamepads = connected
            return false if gamepads.empty?
            return gamepads.any? { |gamepad| button_pressed?(gamepad, name) } unless STICK.has_key?(name)

            before = @sides_held[name]
            @sides_held[name] = held?(name)
            @sides_held[name] && !before
          end

          private

          def connected = NUMBERS.select { |gamepad| ::Raylib.IsGamepadAvailable(gamepad) }

          def held_on?(gamepad, name)
            return ::Raylib.IsGamepadButtonDown(gamepad, @numbers_of_buttons.fetch(name)) unless STICK.has_key?(name)

            axis, side = STICK.fetch(name)
            ::Raylib.GetGamepadAxisMovement(gamepad, ::Raylib.const_get(axis)) * side > DEAD_ZONE
          end

          def button_pressed?(gamepad, name)
            ::Raylib.IsGamepadButtonPressed(gamepad, @numbers_of_buttons.fetch(name))
          end
        end
      end
    end
  end
end

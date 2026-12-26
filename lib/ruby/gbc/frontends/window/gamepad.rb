# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      class Window
        # The first gamepad that is connected, as a device of Frontends::Controls. It may come and go while a game runs:
        # raylib notices, and one that is not there holds nothing. The left stick is four more buttons.
        class Gamepad
          # raylib's number for it.
          FIRST = 0

          # The axis of raylib, and the side of it. Left and up are the negative ones.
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

          # Teaches raylib gamepads that it does not know (Config#gamepad_mappings). It says nothing of what it cannot
          # read. The window has to be open.
          def self.learn(mappings) = ::Raylib.SetGamepadMappings(mappings)

          def initialize
            @numbers = InputNames.gamepad_buttons
            @sides_held = Hash.new(false)
          end

          def held?(name)
            return false unless ::Raylib.IsGamepadAvailable(FIRST)

            STICK.has_key?(name) ? stick_held?(name) : ::Raylib.IsGamepadButtonDown(FIRST, @numbers.fetch(name))
          end

          # raylib does not say it of a stick, so this remembers how each side was when somebody asked.
          def pressed?(name)
            return ::Raylib.IsGamepadButtonPressed(FIRST, @numbers.fetch(name)) unless STICK.has_key?(name)

            before = @sides_held[name]
            @sides_held[name] = held?(name)
            @sides_held[name] && !before
          end

          private

          def stick_held?(name)
            axis, side = STICK.fetch(name)

            ::Raylib.GetGamepadAxisMovement(FIRST, ::Raylib.const_get(axis)) * side > DEAD_ZONE
          end
        end
      end
    end
  end
end

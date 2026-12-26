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

          # Buttons that count as one when all of them are held.
          TOGETHER = { 'both_triggers_1' => %w[left_trigger_1 right_trigger_1] }.freeze

          PARTS = TOGETHER.values.flatten.freeze

          def self.names = InputNames.gamepad_buttons.keys + STICK.keys + TOGETHER.keys

          # Teaches raylib gamepads that it does not know (Config#gamepad_mappings). Its answer says nothing of what it
          # could not read. The window has to be open.
          def self.learn(mappings) = ::Raylib.SetGamepadMappings(mappings)

          def initialize
            @numbers_of_buttons = InputNames.gamepad_buttons
            @held_before = Hash.new(false)
          end

          def held?(name) = connected.any? { |gamepad| held_on?(gamepad, name) }

          # raylib says it only of its own buttons, so this remembers how the other names were when somebody asked.
          # While there is no gamepad it remembers what was before, so a stick that comes back as it went is not pressed
          # again.
          #
          # L alone is pressed when it is let go, and only if R was not held with it. Otherwise who wants both would get
          # first what each does alone.
          def pressed?(name)
            return let_go_alone?(name) if PARTS.include?(name)
            return false if connected.empty?
            return connected.any? { |gamepad| button_pressed?(gamepad, name) } if @numbers_of_buttons.has_key?(name)

            before = @held_before[name]
            @held_before[name] = held?(name)
            @held_before[name] && !before
          end

          private

          # A button that went away with its gamepad was not let go.
          def let_go_alone?(name)
            before = @held_before[name]
            @held_before[name] = held?(name) && (before == :together || part_of_more?(name) ? :together : :alone)

            before == :alone && !@held_before[name] && connected.any?
          end

          # Whether the buttons that count as one with this are held too.
          def part_of_more?(name) = TOGETHER.any? { |both, parts| parts.include?(name) && held?(both) }

          def connected = NUMBERS.select { |gamepad| ::Raylib.IsGamepadAvailable(gamepad) }

          def held_on?(gamepad, name)
            return TOGETHER[name].all? { |button| held_on?(gamepad, button) } if TOGETHER.has_key?(name)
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

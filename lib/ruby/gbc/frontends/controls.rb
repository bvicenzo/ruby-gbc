# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      # What the one who plays wants, whatever it comes from: the buttons of the console that are held, and the other
      # actions, such as to stop the game.
      class Controls
        BUTTONS = {
          a: Joypad::A,
          b: Joypad::B,
          select: Joypad::SELECT,
          start: Joypad::START,
          up: Joypad::UP,
          down: Joypad::DOWN,
          left: Joypad::LEFT,
          right: Joypad::RIGHT
        }.freeze

        # On the console they are the two ends of one cross. No document says what happens with both held, so we never
        # let a game see it.
        OPPOSITE_DIRECTIONS = [Joypad::LEFT | Joypad::RIGHT, Joypad::UP | Joypad::DOWN].freeze

        # `inputs_of_devices` has, for each device, the names of its keys or buttons for each action. A device answers
        # `held?(name)`, and `pressed?(name)`, which is true only in the first frame of those in which it is held.
        def initialize(inputs_of_devices)
          @inputs_of_devices = inputs_of_devices
        end

        # As the number that `Console#buttons=` takes. Of two opposite directions, neither is held.
        def buttons
          held = BUTTONS.sum { |action, button| held?(action) ? button : 0 }

          OPPOSITE_DIRECTIONS.reduce(held) { |buttons, both| buttons.allbits?(both) ? buttons - both : buttons }
        end

        # Whether somebody asks for the action in this frame, and did not in the last one.
        def asked?(action)
          @inputs_of_devices.any? { |device, inputs| inputs.fetch(action).any? { |name| device.pressed?(name) } }
        end

        private

        def held?(action)
          @inputs_of_devices.any? { |device, inputs| inputs.fetch(action).any? { |name| device.held?(name) } }
        end
      end
    end
  end
end

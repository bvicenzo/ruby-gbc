# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Screens
        # Turns buttons that are held into presses, for a menu. A direction that stays held is pressed again and again,
        # after a while, and the other buttons only once.
        class ButtonPresses
          # In frames: a third of a second, and then ten times a second.
          REPEAT_DELAY = 20
          REPEAT_INTERVAL = 6

          DIRECTIONS = Joypad::UP | Joypad::DOWN | Joypad::LEFT | Joypad::RIGHT

          def initialize
            @frames_held = Controls::BUTTONS.values.to_h { |button| [button, 0] }
          end

          # The buttons that are pressed in this frame, from those that are held in it, both as the number that
          # `Console#buttons=` takes.
          def pressed(held)
            @frames_held.keys.sum do |button|
              @frames_held[button] = held.anybits?(button) ? @frames_held[button] + 1 : 0

              pressed?(button) ? button : 0
            end
          end

          private

          def pressed?(button)
            frames = @frames_held[button]
            return frames == 1 if DIRECTIONS.nobits?(button) || frames <= REPEAT_DELAY

            ((frames - 1 - REPEAT_DELAY) % REPEAT_INTERVAL).zero?
          end
        end
      end
    end
  end
end

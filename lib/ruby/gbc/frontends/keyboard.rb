# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      # Which key of the keyboard is what. The names are those of raylib, which stand for places on the keyboard: `KEY_Z`
      # is the key at the bottom left of an American one, whatever is written on it
      # (https://www.glfw.org/docs/latest/input_guide.html#input_key).
      module Keyboard
        BUTTONS = {
          'KEY_UP' => Joypad::UP,
          'KEY_DOWN' => Joypad::DOWN,
          'KEY_LEFT' => Joypad::LEFT,
          'KEY_RIGHT' => Joypad::RIGHT,
          'KEY_X' => Joypad::A,
          'KEY_Z' => Joypad::B,
          'KEY_ENTER' => Joypad::START,
          'KEY_RIGHT_SHIFT' => Joypad::SELECT
        }.freeze

        PAUSE = 'KEY_P'
        SCREENSHOT = 'KEY_S'
        FRAME_RATE = 'KEY_F'
        MUTE = 'KEY_M'
        SAVE_STATE = 'KEY_F5'
        PREVIOUS_SLOT = 'KEY_F6'
        LOAD_STATE = 'KEY_F7'
        NEXT_SLOT = 'KEY_F8'
        QUIT = 'KEY_ESCAPE'

        HELP = <<~TEXT
          Keys:
              arrows        the directions
              X             A
              Z             B
              Enter         Start
              Right Shift   Select
              P             stop the game, or go on
              S             save the picture as a PNG file, in the current folder
              F             hide the frames per second and the JIT, or show them
              M             take the sound away, or give it back
              F5            save the game as it is now, in the slot that is chosen
              F7            go back to what the slot has
              F6, F8        choose the slot before, or the one after: there are 10
              Escape        quit
        TEXT

        # On the console they are the two ends of one cross. No document says what happens with both held, so we never
        # let a game see it.
        OPPOSITE_DIRECTIONS = [Joypad::LEFT | Joypad::RIGHT, Joypad::UP | Joypad::DOWN].freeze

        # The buttons that are held, as the number that `Console#buttons=` takes. The block says whether a key is held.
        # Of two opposite directions, neither is.
        def self.buttons
          held = BUTTONS.sum { |key, button| yield(key) ? button : 0 }

          OPPOSITE_DIRECTIONS.reduce(held) { |buttons, both| buttons.allbits?(both) ? buttons - both : buttons }
        end
      end
    end
  end
end

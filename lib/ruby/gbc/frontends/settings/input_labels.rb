# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Settings
        # What the screen calls the keys and the buttons of a gamepad. raylib names the buttons by their places, and the
        # screen by what a gamepad of Nintendo has there. The others, which that has not, are as on one of Xbox or
        # PlayStation.
        module InputLabels
          GAMEPAD_BUTTONS = {
            'left_face_up' => 'UP',
            'left_face_right' => 'RIGHT',
            'left_face_down' => 'DOWN',
            'left_face_left' => 'LEFT',
            'right_face_up' => 'X',
            'right_face_right' => 'A',
            'right_face_down' => 'B',
            'right_face_left' => 'Y',
            'left_trigger_1' => 'L',
            'left_trigger_2' => 'L2',
            'right_trigger_1' => 'R',
            'right_trigger_2' => 'R2',
            'middle_left' => 'SELECT',
            'middle' => 'HOME',
            'middle_right' => 'START',
            'left_thumb' => 'L3',
            'right_thumb' => 'R3',
            'left_stick_left' => 'STICK LEFT',
            'left_stick_right' => 'STICK RIGHT',
            'left_stick_up' => 'STICK UP',
            'left_stick_down' => 'STICK DOWN',
            'both_triggers_1' => 'L+R'
          }.freeze

          # A key has the name of raylib.
          def self.of(input) = GAMEPAD_BUTTONS.fetch(input) { input.upcase.tr('_', ' ') }

          def self.list(inputs) = inputs.map { |input| of(input) }.join(', ')
        end
      end
    end
  end
end

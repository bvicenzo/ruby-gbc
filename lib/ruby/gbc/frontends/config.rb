# frozen_string_literal: true

require_relative 'config/bindings'
require_relative 'config/entry'

module Ruby
  module Gbc
    module Frontends
      # What the user chose in the config file, which is written in YAML (https://yaml.org):
      #
      #   keys:
      #     a: space
      #     b: [z, left_control]
      #   gamepad:
      #     save_state: left_trigger_1
      #   roms_directory: ~/games/game-boy
      #
      # The first two sections have the same actions. What the file does not name is as in the defaults.
      class Config
        # The file has a mistake. The message says where.
        class InvalidConfig < Gbc::Error; end

        # The names are those of raylib, in small letters, and stand for places on the keyboard: `z` is the key at the
        # bottom left of an American one, whatever is written on it
        # (https://www.glfw.org/docs/latest/input_guide.html#input_key).
        DEFAULT_KEYS = {
          a: %w[x],
          b: %w[z],
          select: %w[right_shift],
          start: %w[enter],
          up: %w[up],
          down: %w[down],
          left: %w[left],
          right: %w[right],
          pause: %w[p],
          screenshot: %w[s],
          frame_rate: %w[f],
          mute: %w[m],
          save_state: %w[f5],
          previous_slot: %w[f6],
          load_state: %w[f7],
          next_slot: %w[f8],
          menu: %w[escape],
          quit: []
        }.freeze

        # The names of raylib too, for places on a gamepad. On those of Nintendo A is on the right and B is the lowest.
        # The actions of the window have none, because it is easy to press one by mistake, but for the menu, which needs
        # two at once.
        DEFAULT_GAMEPAD_BUTTONS = {
          a: %w[right_face_right right_face_up],
          b: %w[right_face_down right_face_left],
          select: %w[middle_left],
          start: %w[middle_right],
          up: %w[left_face_up left_stick_up],
          down: %w[left_face_down left_stick_down],
          left: %w[left_face_left left_stick_left],
          right: %w[left_face_right left_stick_right],
          pause: [],
          screenshot: [],
          frame_rate: [],
          mute: [],
          save_state: [],
          previous_slot: [],
          load_state: [],
          next_slot: [],
          menu: %w[both_triggers_1],
          quit: []
        }.freeze

        # A line of the list of gamepads that programs share: the number of the gamepad, its name, and which of its
        # buttons is which (https://github.com/mdqinc/SDL_GameControllerDB). Lines that start with # are comments.
        MAPPING = /\A(?:\h{32},[^,]+,.+|#.*|)\z/

        SECTIONS = %w[keys gamepad gamepad_mappings roms_directory].freeze

        HELP = <<~TEXT
          Keys, if the file config.yml says no others (README, The controls):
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
              Escape        open the menu, where you can quit, or close it
          A gamepad plays too, with the keyboard or alone. L and R together open the menu.
        TEXT

        # Reads the text of the file. The names are those that exist, of keys and of gamepad buttons. Raises
        # InvalidConfig.
        def self.parse(text, key_names:, gamepad_button_names:)
          keys, gamepad, mappings, roms_directory = Entry.of_file(text).pairs(SECTIONS).values_at(*SECTIONS)
          gamepad_bindings = Bindings.new(DEFAULT_GAMEPAD_BUTTONS, names: gamepad_button_names, kind: 'gamepad button')

          new(
            keys: Bindings.new(DEFAULT_KEYS, names: key_names, kind: 'key').read(keys),
            gamepad_buttons: gamepad_bindings.read(gamepad),
            gamepad_mappings: (mappings_in(mappings) if mappings),
            roms_directory: (roms_directory.text if roms_directory && !roms_directory.text.empty?)
          )
        end

        # raylib does not say when it cannot read them, so at least their form is checked here.
        def self.mappings_in(entry)
          broken = entry.text.lines(chomp: true).find { |line| !line.match?(MAPPING) }
          entry.wrong("#{broken.inspect} is not a line of SDL_GameControllerDB") if broken

          entry.text
        end
        private_class_method :mappings_in

        # For each action, the names of its keys and of its gamepad buttons.
        attr_reader :keys, :gamepad_buttons
        # What raylib should learn of gamepads that it does not know, as text, or nil
        # (https://github.com/mdqinc/SDL_GameControllerDB).
        attr_reader :gamepad_mappings
        # The folder with the games, as it was written, or nil.
        attr_reader :roms_directory

        def initialize(
          keys: DEFAULT_KEYS,
          gamepad_buttons: DEFAULT_GAMEPAD_BUTTONS,
          gamepad_mappings: nil,
          roms_directory: nil
        )
          @keys = keys
          @gamepad_buttons = gamepad_buttons
          @gamepad_mappings = gamepad_mappings
          @roms_directory = roms_directory
        end
      end
    end
  end
end

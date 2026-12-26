# frozen_string_literal: true

require 'psych'
require_relative 'controls'
require_relative 'volume'
require_relative 'window/fit'
require_relative 'window/scale'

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
      #   volume: 70
      #
      # The first two sections have the same actions. What the file does not name is as in the defaults.
      #
      # `keys` and `gamepad_buttons` have, for each action, the names of its inputs. `gamepad_mappings` is what raylib
      # should learn of gamepads that it does not know, as text, or nil
      # (https://github.com/mdqinc/SDL_GameControllerDB). `roms_directory` is the folder with the games, as it was
      # written, or nil. `settings` has a value for each of SETTINGS.
      Config = Data.define(:keys, :gamepad_buttons, :gamepad_mappings, :roms_directory, :settings)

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
          volume_down: %w[minus],
          volume_up: %w[equal],
          full_screen: %w[f11],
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
          volume_down: [],
          volume_up: [],
          full_screen: [],
          save_state: [],
          previous_slot: [],
          load_state: [],
          next_slot: [],
          menu: %w[both_triggers_1],
          quit: []
        }.freeze

        DEFAULT_INPUTS = { keys: DEFAULT_KEYS, gamepad_buttons: DEFAULT_GAMEPAD_BUTTONS }.freeze

        # A line of the list of gamepads that programs share: the number of the gamepad, its name, and which of its
        # buttons is which (https://github.com/mdqinc/SDL_GameControllerDB). Lines that start with # are comments.
        MAPPING = /\A(?:\h{32},[^,]+,.+|#.*|)\z/

        # Of the length of a line that is written.
        NO_LIMIT = -1

        HEADER = <<~TEXT
          # Written by ruby-gbc, which writes this whole file again when you change something on its screens. You can
          # change it too, but your comments will not stay. What it does not name is as if you had never chosen it.
        TEXT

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
              -, =          less or more volume
              F11           fill the monitor, or go back to the window
              F5            save the game as it is now, in the slot that is chosen
              F7            go back to what the slot has
              F6, F8        choose the slot before, or the one after: there are 10
              Escape        open the menu, with the settings and the way out, or close it
          A gamepad plays too, with the keyboard or alone. L and R together open the menu.
        TEXT

        # Reads the text of the file. The names are those that exist, of keys and of gamepad buttons. Raises
        # InvalidConfig.
        def self.parse(text, key_names:, gamepad_button_names:)
          sections = Entry.of_file(text).pairs(SECTIONS)
          keys, gamepad, mappings, roms_directory = sections.values_at(*SECTIONS)
          gamepad_bindings = Bindings.new(DEFAULT_GAMEPAD_BUTTONS, names: gamepad_button_names, kind: 'gamepad button')

          new(
            keys: Bindings.new(DEFAULT_KEYS, names: key_names, kind: 'key').read(keys),
            gamepad_buttons: gamepad_bindings.read(gamepad),
            gamepad_mappings: (mappings_in(mappings) if mappings),
            roms_directory: (roms_directory.text if roms_directory && !roms_directory.text.empty?),
            settings: settings_in(sections)
          )
        end

        # raylib does not say when it cannot read them, so at least their form is checked here.
        def self.mappings_in(entry)
          broken = entry.text.lines(chomp: true).find { |line| !line.match?(MAPPING) }
          entry.wrong("#{broken.inspect} is not a line of SDL_GameControllerDB") if broken

          entry.text
        end

        def self.settings_in(sections)
          SETTINGS.to_h do |name, setting|
            entry = sections[name.to_s]
            [name, entry && !entry.empty? ? setting.read(entry) : setting.default]
          end
        end
        private_class_method :mappings_in, :settings_in

        def initialize(
          keys: DEFAULT_KEYS,
          gamepad_buttons: DEFAULT_GAMEPAD_BUTTONS,
          gamepad_mappings: nil,
          roms_directory: nil,
          settings: DEFAULT_SETTINGS
        )
          super
        end

        def with_setting(name, value) = with(settings: { **settings, name => value })

        # `device` is `:keys` or `:gamepad_buttons`. The action has this input, and only this one, and the action that
        # had it does not have it any more. A button of the console is never left with nothing, because the menus need
        # them: it gets the input that the action had before, or else keeps its own, and then the action does not get
        # it.
        def bind(device, action, input) = give(device, action, [input])

        # The action has its default inputs again, but for those that the way into the menu has. If that has them all,
        # nothing changes.
        def restore(device, action)
          defaults = DEFAULT_INPUTS.dig(device, action)
          inputs = defaults - public_send(device).fetch(:menu)

          inputs.empty? && defaults.any? ? self : give(device, action, inputs)
        end

        # All of them, except the way into the menu, which stays as it is. An action whose defaults that has keeps its
        # own.
        def restore_all(device)
          before = public_send(device)
          defaults = DEFAULT_INPUTS.fetch(device)
          free = defaults.except(:menu).transform_values { |inputs| inputs - before.fetch(:menu) }
          inputs = free.to_h do |action, names|
            [action, names.empty? && defaults[action].any? ? before[action] - free.values.flatten : names]
          end

          with(device => { **before, **inputs })
        end

        # This one, with what is different in `after` from what was in `before`. The file may have been changed by hand
        # while the program was running, and what the program did not change is as the file says.
        def with_changes(before:, after:)
          changed_settings = after.settings.reject { |name, value| value == before.settings[name] }
          changed_inputs = DEFAULT_INPUTS.keys.to_h { |device| [device, after.public_send(device)] }
          changed_inputs.reject! { |device, inputs| inputs == before.public_send(device) }

          with(**changed_inputs, settings: { **settings, **changed_settings })
        end

        # The action that has the input, or nil.
        def owner_of(device, input) = public_send(device).find { |_action, inputs| inputs.include?(input) }&.first

        # The text of a file that says the same.
        def to_yaml
          chosen = {
            'keys' => chosen_inputs(:keys),
            'gamepad' => chosen_inputs(:gamepad_buttons),
            'gamepad_mappings' => gamepad_mappings,
            'roms_directory' => roms_directory,
            **settings.reject { |name, value| value == DEFAULT_SETTINGS[name] }.transform_keys(&:to_s)
          }.compact
          return HEADER if chosen.empty?

          HEADER + Psych.dump(chosen, line_width: NO_LIMIT).delete_prefix("---\n")
        end

        private

        def give(device, action, inputs)
          before = public_send(device)
          free = before.fetch(action) - inputs
          others = before.except(action).to_h do |other, names|
            left = names - inputs
            left = [free.shift || names.first] if left.empty? && names.any? && Controls::BUTTONS.has_key?(other)
            [other, left]
          end

          with(device => { **before, **others, action => inputs - others.values.flatten })
        end

        # Only those of the actions that do not have their defaults, or nil when all have.
        def chosen_inputs(device)
          chosen = public_send(device).reject { |action, inputs| inputs == DEFAULT_INPUTS.dig(device, action) }

          chosen.transform_keys(&:to_s) unless chosen.empty?
        end
      end
    end
  end
end

require_relative 'config/bindings'
require_relative 'config/entry'
require_relative 'config/setting'
require_relative 'config/settings'

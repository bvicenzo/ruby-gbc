# frozen_string_literal: true

require 'yaml'

module Ruby
  module Gbc
    class Joypad
      # The buttons of a whole run, written down before it, so that the run can be repeated exactly. It is a YAML list.
      # Each line says which buttons are held from a frame on, until the next line:
      #
      #     - frame: 120
      #       held: [start]
      #     - frame: 125
      #       held: []
      #
      # The first frame is the 0. Nothing is held before the first line.
      class Script
        # The text is not a script. The message says what is wrong.
        class Invalid < Gbc::Error; end

        BUTTONS = {
          'right' => RIGHT,
          'left' => LEFT,
          'up' => UP,
          'down' => DOWN,
          'a' => A,
          'b' => B,
          'select' => SELECT,
          'start' => START
        }.freeze

        # From this frame on, these buttons are held, as the number that `Joypad#buttons=` takes.
        Change = Data.define(:frame, :buttons)

        # Raises Invalid, or Ruby's own Errno error when the file cannot be read.
        def self.load(path) = parse(File.read(path))

        # Raises Invalid.
        def self.parse(text)
          lines = YAML.safe_load(text) || []
          unless lines.is_a?(Array) && lines.all?(Hash)
            raise Invalid, 'an input script is a list of lines with `frame` and `held`'
          end

          new(lines.each.with_index(1).map { |line, number| change_in(line, number) })
        rescue Psych::SyntaxError => error
          raise Invalid, "the input script is not YAML: #{error.message}"
        end

        def self.change_in(line, number)
          frame, held = line.values_at('frame', 'held')
          unless frame.is_a?(Integer) && !frame.negative?
            raise Invalid, "the line #{number} of the input script needs a `frame`, a number from 0 on"
          end
          unless held.is_a?(Array)
            raise Invalid, "the line #{number} of the input script needs `held`, a list of buttons"
          end

          Change.new(frame:, buttons: held.reduce(0) { |buttons, name| buttons | button_named(name) })
        end
        private_class_method :change_in

        def self.button_named(name)
          BUTTONS.fetch(name) do
            *others, last = BUTTONS.keys
            raise Invalid, "there is no button #{name.inspect}: they are #{others.join(', ')} and #{last}"
          end
        end
        private_class_method :button_named

        # Raises Invalid if the changes are not in order.
        def initialize(changes)
          changes.each_cons(2) do |before, after|
            next if after.frame > before.frame

            raise Invalid, "the frame #{after.frame} of the input script does not come after the #{before.frame}"
          end

          @changes = changes
        end

        def buttons_at(frame)
          change = @changes.rfind { |candidate| candidate.frame <= frame }

          change ? change.buttons : 0
        end
      end
    end
  end
end

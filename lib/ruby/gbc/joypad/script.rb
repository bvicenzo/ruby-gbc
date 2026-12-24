# frozen_string_literal: true

require 'yaml'

module Ruby
  module Gbc
    class Joypad
      # The buttons of a whole run, written down before it, so that the run can be repeated exactly. It is a YAML list.
      # Each entry says which buttons are held from a frame on, until the next entry:
      #
      #     - frame: 120
      #       held: [start]
      #     - frame: 125
      #       held: []
      #
      # The first frame is the 0. Nothing is held before the first entry.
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
          entries = YAML.safe_load(text, fallback: [])
          unless entries.is_a?(Array) && entries.all?(Hash)
            raise Invalid, 'an input script is a list of entries with `frame` and `held`'
          end

          new(entries.each.with_index(1).map { |entry, number| change_in(entry, number) })
        rescue Psych::Exception => error
          raise Invalid, "the input script cannot be read: #{error.message}"
        end

        def self.change_in(entry, number)
          frame, held = entry.values_at('frame', 'held')
          unless frame.is_a?(Integer) && !frame.negative?
            raise Invalid, "the entry #{number} of the input script needs a whole `frame`, from 0 on"
          end
          unless held.is_a?(Array)
            raise Invalid, "the entry #{number} of the input script needs `held`, a list of buttons"
          end

          Change.new(frame:, buttons: buttons_named(held, number))
        end
        private_class_method :change_in

        def self.buttons_named(names, number)
          unknown = names - BUTTONS.keys
          return BUTTONS.values_at(*names).reduce(0, :|) if unknown.empty?

          *others, last = BUTTONS.keys
          unknown_button = "the entry #{number} of the input script has no button #{unknown.first.inspect}"
          raise Invalid, "#{unknown_button}: they are #{others.join(', ')} and #{last}"
        end
        private_class_method :buttons_named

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

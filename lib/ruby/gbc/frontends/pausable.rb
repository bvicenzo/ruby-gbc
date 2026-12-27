# frozen_string_literal: true

require_relative 'held_over'
require_relative 'pause'
require_relative 'settings'

module Ruby
  module Gbc
    module Frontends
      # The window of a game, with the menu that opens over it. For the Driver it is a frontend like any other: while
      # the menu is open it is paused, and shows the menu in the place of the picture that it is given.
      class Pausable
        # What to do when it is closed: `:restart`, `:back_to_list`, or nil when nobody chose either.
        attr_reader :what_next

        # `entries` are those of the menu (Pause::Menu::LABELS), `state_slots` the Saves::StateSlots of the game,
        # and `state_pictures` its Saves::StatePictures. `preferences` are the CommandLine::Preferences.
        def initialize(window, state_slots:, state_pictures:, preferences:, entries:)
          @window = window
          @state_slots = state_slots
          @state_pictures = state_pictures
          @preferences = preferences
          @entries = entries
          @presses = Screens::ButtonPresses.new
          @held_over = HeldOver.new(window.buttons)
          @menu = nil
          @what_next = nil
        end

        def closed? = @window.closed? || !@what_next.nil?

        def paused? = !@menu.nil? || @window.paused?

        def buttons = @held_over.filter(@window.buttons)

        def play(samples) = @window.play(samples)

        def present(frame_buffer)
          return present_menu if @menu

          @window.present(frame_buffer)
          open_menu(frame_buffer) if @window.menu_asked?
        end

        private

        # What is held since before the menu was not pressed in it.
        def open_menu(frame_buffer)
          @presses.pressed(@window.buttons)
          @menu = Pause::Menu.new(
            entries: @entries,
            background: Screens::Zoom.twice(Screens::Shade.darken(frame_buffer)),
            presses: @presses,
            screens: screens_of_states.merge(
              Settings.screens(preferences: @preferences, window: @window, presses: @presses)
            ),
            unavailable: @state_slots.written.empty? ? [:load_state] : []
          )
        end

        def screens_of_states
          Pause::SlotPicker::ACTIONS.to_h do |action|
            [action, -> { Pause::SlotPicker.new(action, state_slots: @state_slots, state_pictures: @state_pictures) }]
          end
        end

        def present_menu
          entry = @menu.show_in(@window)

          close_menu(entry) if entry
        end

        def close_menu(entry)
          @menu = nil
          @window.go_on
          @held_over = HeldOver.new(@window.buttons)
          obey(entry)
          problem = @preferences.save
          @window.say(problem) if problem
        end

        def obey(entry)
          case entry
          when :save_state then @window.say(@state_slots.save)
          when :load_state then @window.say(@state_slots.load)
          when :quit then @window.shut
          when :restart, :back_to_list then @what_next = entry
          end
        end
      end
    end
  end
end

# frozen_string_literal: true

require_relative 'held_over'
require_relative 'pause'

module Ruby
  module Gbc
    module Frontends
      # The window of a game, with the menu that opens over it. For the Driver it is a frontend like any other: while
      # the menu is open it is paused, and shows the menu in the place of the picture that it is given.
      class Pausable
        # What to do when it is closed: `:restart`, `:back_to_list`, or nil when nobody chose either.
        attr_reader :what_next

        # `entries` are those of the menu (Pause::Menu::LABELS), `state_slots` the Saves::StateSlots of the game,
        # and `state_pictures` its Saves::StatePictures.
        def initialize(window, state_slots:, state_pictures:, entries:)
          @window = window
          @state_slots = state_slots
          @state_pictures = state_pictures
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
            background: frame_buffer,
            presses: @presses,
            state_slots: @state_slots,
            state_pictures: @state_pictures
          )
        end

        def present_menu
          entry = @menu.choice(@window.buttons)
          return close_menu(entry) if entry

          @window.present_menu(@menu.picture)
          close_menu(:resume) if @window.menu_asked?
        end

        def close_menu(entry)
          @menu = nil
          @window.go_on
          @held_over = HeldOver.new(@window.buttons)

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

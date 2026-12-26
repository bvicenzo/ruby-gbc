# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Pause
        # The menu. It only says what was chosen, and somebody else does it.
        class Menu
          LABELS = {
            resume: 'RESUME',
            save_state: 'SAVE STATE',
            load_state: 'LOAD STATE',
            restart: 'START AGAIN',
            back_to_list: 'BACK TO LIST',
            quit: 'QUIT'
          }.freeze
          TITLE = 'MENU'

          # `entries` are some of LABELS, and `background` the picture that was there before. `presses` is a
          # Screens::ButtonPresses. When the entries have states, `state_slots` is the Saves::StateSlots of the game,
          # and `state_pictures` its Saves::StatePictures.
          def initialize(entries:, background:, presses:, state_slots: nil, state_pictures: nil)
            @presses = presses
            @state_slots = state_slots
            @state_pictures = state_pictures
            unavailable = state_slots && state_slots.written.empty? ? [:load_state] : []
            @choices = Screens::Choices.new(entries, unavailable:)
            @background = Screens::Shade.darken(background)
            @screen = Screen.new
            @slot_picker = nil
          end

          # To be asked once in each frame, with the buttons that are held. The entry that was chosen, or nil. For the
          # states, the slot is the current one of the StateSlots by then.
          def choice(buttons)
            pressed = @presses.pressed(buttons)
            return choose_slot(pressed) if @slot_picker

            entry = @choices.choice(pressed)
            return :resume if entry == Screens::Choices::BACK
            return entry unless SlotPicker::ACTIONS.include?(entry)

            open_slot_picker(entry)
          end

          def picture
            return @slot_picker.picture if @slot_picker

            @screen.menu(background: @background, title: TITLE, choices: @choices, labels: LABELS)
          end

          private

          def open_slot_picker(action)
            title = LABELS.fetch(action)
            @slot_picker = SlotPicker.new(action, title:, state_slots: @state_slots, state_pictures: @state_pictures)
            nil
          end

          # Back from the slots is the menu again, on the same entry.
          def choose_slot(pressed)
            slot = @slot_picker.choice(pressed)
            return unless slot

            @slot_picker = nil
            return if slot == Screens::Choices::BACK

            @state_slots.choose(slot)
            @choices.focus
          end
        end
      end
    end
  end
end

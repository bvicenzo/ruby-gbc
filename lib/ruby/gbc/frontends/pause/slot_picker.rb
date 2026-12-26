# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Pause
        # Chooses the slot of a state by its picture. Any slot will do to save, and only those with a state to load.
        class SlotPicker
          TITLES = { save_state: 'SAVE STATE', load_state: 'LOAD STATE' }.freeze

          # `action` is one of TITLES, `state_slots` the Saves::StateSlots of the game, and `state_pictures` its
          # Saves::StatePictures.
          def initialize(action, state_slots, state_pictures)
            @title = TITLES.fetch(action)
            @written = state_slots.written
            all = state_slots.all
            @choices = Screens::Choices.new(
              all,
              unavailable: action == :load_state ? all - @written : [],
              focus: state_slots.current
            )
            # To make a picture takes some thousandths of a second, so each is made only once, and when it is needed.
            @pictures = Hash.new { |pictures, slot| pictures[slot] = state_pictures.picture_of(slot) }
            @screen = Screen.new
          end

          # The slot that was chosen, Screens::Choices::BACK, or nil, from the buttons that are pressed in this frame.
          def choice(pressed) = @choices.choice(pressed)

          def picture
            @screen.slots(title: @title, choices: @choices, written: @written, picture: @pictures[@choices.focus])
          end
        end
      end
    end
  end
end

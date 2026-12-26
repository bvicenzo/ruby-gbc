# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Pause
        # Chooses the slot of a state by its picture. Any slot will do to save, and only those with a state to load.
        class SlotPicker
          ACTIONS = %i[save_state load_state].freeze

          # `action` is one of ACTIONS, `state_slots` the Saves::StateSlots of the game, and `state_pictures` its
          # Saves::StatePictures.
          def initialize(action, state_slots:, state_pictures:)
            @action = action
            @state_slots = state_slots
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

          # The action, when a slot was chosen, which is then the current one of the StateSlots. Otherwise
          # Screens::Choices::BACK, or nil, from the buttons that are pressed in this frame.
          def choice(pressed)
            slot = @choices.choice(pressed)
            return slot if [Screens::Choices::BACK, nil].include?(slot)

            @state_slots.choose(slot)
            @action
          end

          # It never waits for any key at all.
          def listening? = false

          def picture
            @screen.slots(
              title: Menu::LABELS.fetch(@action),
              choices: @choices,
              written: @written,
              picture: @pictures[@choices.focus]
            )
          end
        end
      end
    end
  end
end

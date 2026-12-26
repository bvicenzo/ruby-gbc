# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Screens
        # The entries of a menu, one below the other. Up and down go through them, A and Start choose, and B goes back.
        class Choices
          CHOOSE = Joypad::A | Joypad::START
          # What `choice` gives for B.
          BACK = :back

          attr_reader :entries

          # There is at least one entry, and `rows` of them are seen. Those that are `unavailable` cannot be chosen.
          def initialize(entries, unavailable: [], focus: entries.first, rows: entries.size)
            @entries = entries
            @unavailable = unavailable
            @cursor = Cursor.new(size: entries.size, rows:, focus: entries.index(focus))
          end

          def focus = @entries.fetch(@cursor.focus)

          def available?(entry) = !@unavailable.include?(entry)

          def colour_of(entry)
            return Colours::QUIET unless available?(entry)

            entry == focus ? Colours::HIGHLIGHT : Colours::TEXT
          end

          def seen = @entries[@cursor.seen]

          def more_above? = @cursor.more_above?

          def more_below? = @cursor.more_below?

          # The entry that was chosen, BACK, or nil, from the buttons that are pressed in this frame.
          def choice(pressed)
            return BACK if pressed.anybits?(Joypad::B)

            @cursor.move(-1) if pressed.anybits?(Joypad::UP)
            @cursor.move(1) if pressed.anybits?(Joypad::DOWN)

            focus if pressed.anybits?(CHOOSE) && available?(focus)
          end
        end
      end
    end
  end
end

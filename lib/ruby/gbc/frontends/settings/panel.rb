# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Settings
        # The settings that have one value each. Left and right go through the values of the one in focus.
        class Panel
          LABELS = {
            volume: 'VOLUME',
            scale: 'SIZE',
            full_screen: 'FULLSCREEN',
            fit: 'FIT',
            colour_correction: 'COLOURS',
            model: 'CONSOLE',
            palette: 'PALETTE'
          }.freeze
          NOTES = {
            volume: [],
            scale: ['TIMES THE SIZE OF', 'THE CONSOLE\'S SCREEN'],
            full_screen: ['THE GAME FILLS', 'THE MONITOR'],
            fit: ['HOW THE PICTURE', 'FILLS THE MONITOR'],
            colour_correction: ['SOFT, AS THE SCREEN', 'OF THE COLOR, OR RAW'],
            model: ['FOR THE NEXT GAME', 'THAT YOU CHOOSE'],
            palette: ['OF OLD GAMES ON THE', 'COLOR, THE NEXT TIME']
          }.freeze
          VALUES = {
            full_screen: { true => 'ON', false => 'OFF' },
            colour_correction: { true => 'SOFT', false => 'RAW' },
            model: { Models::DMG => 'GREYS', Models::CGB => 'COLOR' }
          }.freeze
          # What the program chooses by itself.
          AUTOMATIC = 'AUTO'
          TITLE = 'SETTINGS'
          HINT = 'LEFT RIGHT   B: BACK'
          MUTED = 'MUTED'

          # `preferences` are the CommandLine::Preferences.
          def initialize(preferences)
            @preferences = preferences
            @choices = Screens::Choices.new(LABELS.keys)
            @screen = Screen.new
          end

          # Screens::Choices::BACK, or nil, from the buttons that are pressed in this frame.
          def choice(pressed)
            return Screens::Choices::BACK if @choices.choice(pressed) == Screens::Choices::BACK

            turn(-1) if pressed.anybits?(Joypad::LEFT)
            turn(1) if pressed.anybits?(Joypad::RIGHT)
          end

          # It never waits for any key at all.
          def listening? = false

          def picture
            rows = LABELS.to_h { |setting, label| [setting, [label, text_of(setting, @preferences.value(setting))]] }

            @screen.draw(titles: [TITLE], choices: @choices, rows:, notes: NOTES.fetch(@choices.focus), hint: HINT)
          end

          private

          # It stops at both ends.
          def turn(step)
            setting = @choices.focus
            values = @preferences.values(setting)
            place = values.index(@preferences.value(setting)) + step

            @preferences.change(setting, values[place.clamp(0, values.size - 1)])
            nil
          end

          def text_of(setting, value)
            case setting
            when :volume then @preferences.muted? ? MUTED : "#{value}%"
            when :scale then "#{value}X"
            else VALUES.dig(setting, value) || value&.upcase || AUTOMATIC
            end
          end
        end
      end
    end
  end
end

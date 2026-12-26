# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      module Settings
        # Chooses the key and the button of the gamepad of each action. Left and right change between the two, A waits
        # for a new one, and Select brings back the one that the action had at first. What opens the menu is shown, but
        # cannot be changed here: it is the way out, and a gamepad without it would be stuck.
        class Controls
          LABELS = {
            a: 'A',
            b: 'B',
            select: 'SELECT',
            start: 'START',
            up: 'UP',
            down: 'DOWN',
            left: 'LEFT',
            right: 'RIGHT',
            pause: 'PAUSE',
            screenshot: 'PICTURE',
            frame_rate: 'SPEED',
            mute: 'MUTE',
            volume_down: 'VOLUME -',
            volume_up: 'VOLUME +',
            full_screen: 'FULLSCREEN',
            save_state: 'SAVE STATE',
            previous_slot: 'SLOT -',
            load_state: 'LOAD STATE',
            next_slot: 'SLOT +',
            menu: 'MENU',
            quit: 'QUIT'
          }.freeze
          # The entry that brings back all of a device.
          DEFAULTS = :defaults
          DEFAULTS_LABEL = 'RESET ALL'
          FIXED = :menu

          DEVICES = %i[keys gamepad_buttons].freeze
          SUBTITLES = { keys: '[KEYBOARD]  GAMEPAD', gamepad_buttons: ' KEYBOARD  [GAMEPAD]' }.freeze
          PROMPTS = { keys: 'PRESS A KEY FOR', gamepad_buttons: 'PRESS A BUTTON FOR' }.freeze
          TITLE = 'CONTROLS'
          HINT = 'A SET  SELECT RESET'

          # `preferences` are the CommandLine::Preferences, and `presses` the Screens::ButtonPresses of the menu.
          def initialize(preferences:, window:, presses:)
            @preferences = preferences
            @window = window
            @presses = presses
            entries = [*LABELS.keys, DEFAULTS]
            @choices = Screens::Choices.new(entries, unavailable: [FIXED], rows: Screen::ENTRY_ROWS)
            @screen = Screen.new
            @device = DEVICES.first
            @capture = nil
            @news = []
          end

          # Whether it waits for any key at all.
          def listening? = !@capture.nil?

          def stop_listening
            @capture = nil
          end

          # Screens::Choices::BACK, or nil, from the buttons that are pressed in this frame.
          def choice(pressed)
            return listen if listening?

            @news = [] unless pressed.zero?
            entry = @choices.choice(pressed)
            return entry if entry == Screens::Choices::BACK

            change_device if pressed.anybits?(Joypad::LEFT | Joypad::RIGHT)
            obey(entry, pressed)
            nil
          end

          def picture
            @screen.draw(
              titles: [TITLE, SUBTITLES.fetch(@device)],
              choices: @choices,
              rows: @choices.seen.to_h { |entry| [entry, row_of(entry)] },
              notes: listening? ? prompt : notes,
              hint: listening? ? "STOP: #{way_out}" : HINT
            )
          end

          private

          def inputs_of(action) = @preferences.config.public_send(@device).fetch(action)

          # What stops the wait: a key and a button that open the menu, whichever device it waits for.
          def way_out
            InputLabels.list(DEVICES.filter_map { |device| @preferences.config.public_send(device).fetch(FIXED).first })
          end

          def change_device
            @device = (DEVICES - [@device]).first
          end

          def obey(entry, pressed)
            if entry == DEFAULTS
              change_config(@preferences.config.restore_all(@device))
            elsif entry
              start_listening(entry)
            elsif pressed.anybits?(Joypad::SELECT) && ![FIXED, DEFAULTS].include?(@choices.focus)
              change_config(@preferences.config.restore(@device, @choices.focus))
            end
          end

          # The A that chose the entry is pressed now, and is not the answer.
          def start_listening(action)
            @window.pressed_inputs(@device)
            @capture = Capture.new(action)
          end

          # What opens the menu is no answer either: the menu is told of it, and stops this.
          def listen
            input = @capture.heard(@window.pressed_inputs(@device) - inputs_of(FIXED))
            return unless input

            give(@capture.action, input) unless input == Capture::NOTHING
            stop_listening
          end

          def give(action, input)
            owner = @preferences.config.owner_of(@device, input)
            change_config(@preferences.config.bind(@device, action, input))
            @news = news_about(input, owner) if owner && owner != action
          end

          def news_about(input, owner)
            label = LABELS.fetch(owner)
            left = inputs_of(owner)
            return ["#{InputLabels.of(input)} IS ALL THAT", "#{label} HAS"] if left.include?(input)

            ["WAS OF #{label}", "#{label}: #{left.empty? ? 'NOTHING' : InputLabels.list(left)}"]
          end

          # What is held now was not pressed for what it does from now on.
          def change_config(config)
            @preferences.config = config
            @presses.pressed(@window.buttons)
          end

          def row_of(entry)
            return [DEFAULTS_LABEL, ''] if entry == DEFAULTS

            [LABELS.fetch(entry), InputLabels.list(inputs_of(entry))]
          end

          def prompt = [PROMPTS.fetch(@device), "#{LABELS.fetch(@capture.action)} (#{@capture.seconds_left})"]

          # The last change, or all that the action in focus has, which may be more than its row shows.
          def notes
            return @news if @news.any? || @choices.focus == DEFAULTS

            TextRows.of(InputLabels.list(inputs_of(@choices.focus)), columns: Screens::Canvas::COLUMNS)
          end
        end
      end
    end
  end
end

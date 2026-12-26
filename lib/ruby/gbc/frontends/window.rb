# frozen_string_literal: true

require_relative '../error_sentence'
require_relative 'config'
require_relative 'controls'
require_relative 'frame_pacing'
require_relative 'frame_rate'
require_relative 'jit'
require_relative 'notice'
require_relative 'sound_pacing'
require_relative 'text_rows'
require_relative 'volume'

module Ruby
  module Gbc
    module Frontends
      # Plays in a window, with the keyboard and a gamepad, at the pace of the real console. The sound card gives the
      # pace, if there is one.
      class Window
        # There is no window to play in. The message says why.
        class NotAvailable < Gbc::Error; end

        TITLE = 'ruby-gbc'
        # Of the text over the picture, in pixels of the monitor.
        TEXT_MARGIN = 8
        TEXT_SIZE = 20
        WIDEST_LETTER = 'W'
        # What can be asked for besides the buttons of the console.
        ACTIONS = (Config::DEFAULT_KEYS.keys - Controls::BUTTONS.keys).freeze
        VOLUME_ACTIONS = %i[mute volume_down volume_up].freeze
        # As long as a frame.
        SILENCE = Array.new(SoundPacing::CHUNK_SIZE, 0).freeze

        # How many times larger than the console's the picture is.
        attr_reader :scale
        # A Volume. It changes with the keys too.
        attr_reader :volume

        # `messages` gets what there is to say to who plays. `sound` is a SoundStream, or nil when nobody hears it. A
        # window that is `hidden` is for the specs. It shows a menu until a game starts. Raises NotAvailable.
        def initialize(messages: $stdout, scale: Scale::DEFAULT, sound: nil, hidden: false)
          Library.load
          open_window(scale, hidden:)
          @messages = messages
          follow(Config.new)
          # Others than those of the controls, because each remembers how its inputs were when somebody asked.
          @listeners = { keys: Keyboard.new, gamepad_buttons: Gamepad.new }
          @notice = Notice.new
          @shut = false
          @rate_shown = true
          @sound = sound
          @volume = Volume.new
          @colour_correction = false
          @pacing = sound ? SoundPacing.new(stream: sound) : FramePacing.new
          @frame_rate = FrameRate.new
          show_menu
        end

        # From now on only menus are shown, until a game starts.
        def show_menu
          start_over
          @of_the_color = false
          correct_colours
        end

        # From now on the pictures are those of a game. `screenshots` answers `save(frame_buffer)`, and `state_slots`
        # are the Saves::StateSlots of the game. A game that is not `of_the_color` has the greys of the original, and
        # nothing to correct. Raises NotAvailable.
        def show_game(screenshots:, state_slots:, of_the_color: false)
          start_over
          @pacing.start_over if @sound
          @screenshots = screenshots
          @state_slots = state_slots
          @of_the_color = of_the_color
          correct_colours
        end

        # From now on the colours of the Color are as its screen shows them, or are not. Raises NotAvailable.
        def colour_correction=(wanted)
          @colour_correction = wanted
          correct_colours
        end

        def volume=(volume)
          @volume = volume
          @sound&.gain = volume.gain
        end

        # The largest scale that fits the monitor.
        def largest_scale = fitting(Scale::CHOICES.last)

        # The size of the window changes too, if the system lets it, and it goes to the middle of the monitor.
        def scale=(wanted_scale)
          @scale = fitting(wanted_scale)
          ::Raylib.SetWindowSize(width, height)
          go_to_the_middle
        end

        # Shows a sentence for a while.
        def say(text) = @notice.show(text)

        # From now on, the keys and the buttons of the gamepad are those of a Config.
        def follow(config)
          Gamepad.learn(config.gamepad_mappings) if config.gamepad_mappings
          @controls = Controls.new(Keyboard.new => config.keys, Gamepad.new => config.gamepad_buttons)
        end

        # Whether who plays wants out of what the window shows, with the key for that or by closing the window.
        def closed? = shut? || @quit

        # Whether somebody closed the window itself. raylib says it only once.
        def shut? = @shut ||= ::Raylib.WindowShouldClose

        # As if somebody closed it.
        def shut
          @shut = true
        end

        # Whether who plays asked for the menu, or to close it, in the last frame.
        def menu_asked? = @menu_asked

        def paused? = @paused

        # Ends the pause.
        def go_on
          @paused = false
        end

        def buttons = @controls.buttons

        def play(samples) = @pacing.play(samples)

        # Shows the picture of a game, does what was asked for with the keys or the gamepad, and waits for the time of
        # the next frame.
        def present(frame_buffer)
          # While it is paused nobody hands over any sound, so the card gets silence.
          @pacing.play(SILENCE) if @paused
          asked = obey
          obey_about_game(asked, frame_buffer)
          show(frame_buffer, text)
        end

        # The same for the picture of a menu, over a game or not. There what is asked for the game does nothing, and
        # there is no sound. While the menu waits for any key at all, it is `listening`, and then only the way into the
        # menu does something.
        def present_menu(picture, listening: false)
          @pacing.play(SILENCE)
          listening ? @menu_asked = asked.include?(:menu) : obey
          show(picture, nil)
        end

        # The names of the inputs that are pressed in this frame. `device` is `:keys` or `:gamepad_buttons`. To be asked
        # in every frame, from one before the first that matters.
        def pressed_inputs(device)
          listener = @listeners.fetch(device)

          listener.class.names.select { |name| listener.pressed?(name) }
        end

        def close
          @picture.close
          ::Raylib.CloseWindow
        end

        private

        def start_over
          @paused = false
          @quit = false
          @menu_asked = false
        end

        # Whatever stops this half way, Ctrl+C too, leaves no window behind.
        def open_window(wanted_scale, hidden:)
          @scale = scale_of_monitor(wanted_scale)
          create_window(@scale)
          @picture = Picture.new
          ::Raylib.ClearWindowState(::Raylib::FLAG_WINDOW_HIDDEN) unless hidden
          opened = true
        ensure
          ::Raylib.CloseWindow if !opened && ::Raylib.IsWindowReady
        end

        # raylib knows the size of the monitor only while a window is open, so this opens one that nobody sees. To
        # change its size would take longer: the system does that when it can, and the first pictures would come out
        # small.
        def scale_of_monitor(wanted_scale)
          create_window(Scale::SMALLEST)
          fitting(wanted_scale)
        ensure
          ::Raylib.CloseWindow if ::Raylib.IsWindowReady
        end

        def fitting(wanted_scale)
          monitor = ::Raylib.GetCurrentMonitor

          Scale.fitting(
            wanted_scale,
            width: ::Raylib.GetMonitorWidth(monitor),
            height: ::Raylib.GetMonitorHeight(monitor)
          )
        end

        # The top left corner stays on the monitor, even when the window is larger.
        def go_to_the_middle
          monitor = ::Raylib.GetCurrentMonitor
          origin = ::Raylib.GetMonitorPosition(monitor)
          left = (::Raylib.GetMonitorWidth(monitor) - width) / 2
          top = (::Raylib.GetMonitorHeight(monitor) - height) / 2

          ::Raylib.SetWindowPosition(origin[:x].to_i + [left, 0].max, origin[:y].to_i + [top, 0].max)
        end

        def width = Ppu::Picture::WIDTH * @scale

        def height = Ppu::Picture::HEIGHT * @scale

        def correct_colours
          @picture.correct_colours(@of_the_color && @colour_correction)
        end

        # It is hidden, and raylib puts it in the middle of the monitor.
        def create_window(scale)
          ::Raylib.SetTraceLogLevel(::Raylib::LOG_ERROR)
          # raylib stops the program while its window is minimised, and then not even Ctrl+C ends it, unless it is told
          # to run always.
          ::Raylib.SetConfigFlags(::Raylib::FLAG_WINDOW_HIDDEN | ::Raylib::FLAG_WINDOW_ALWAYS_RUN)
          ::Raylib.InitWindow(Ppu::Picture::WIDTH * scale, Ppu::Picture::HEIGHT * scale, TITLE)
          raise NotAvailable, 'no window could be opened: is there a display?' unless ::Raylib.IsWindowReady

          # raylib would close the window at Escape by itself. We look at that key with the others.
          ::Raylib.SetExitKey(::Raylib::KEY_NULL)
        end

        # Every action is asked about in every frame, because a device may remember how it was for the next one.
        def asked = ACTIONS.select { |action| @controls.asked?(action) }

        # What is the same in a game and in a menu. Gives all that was asked for in this frame.
        def obey
          asked_now = asked
          @quit = true if asked_now.include?(:quit)
          @menu_asked = asked_now.include?(:menu)
          obey_about_volume(asked_now)

          asked_now
        end

        def obey_about_volume(asked)
          return unless asked.intersect?(VOLUME_ACTIONS)

          changed = @volume
          changed = changed.toggle_mute if asked.include?(:mute)
          changed = changed.down if asked.include?(:volume_down)
          changed = changed.up if asked.include?(:volume_up)
          self.volume = changed
          @notice.show(changed.to_s)
        end

        def obey_about_game(asked, frame_buffer)
          @paused = !@paused if asked.include?(:pause)
          @rate_shown = !@rate_shown if asked.include?(:frame_rate)
          save(frame_buffer) if asked.include?(:screenshot)
          obey_about_states(asked)
        end

        # The picture of a state that is loaded comes in the next frame.
        def obey_about_states(asked)
          @notice.show(@state_slots.save) if asked.include?(:save_state)
          @notice.show(@state_slots.load) if asked.include?(:load_state)
          @notice.show(@state_slots.choose_previous) if asked.include?(:previous_slot)
          @notice.show(@state_slots.choose_next) if asked.include?(:next_slot)
        end

        # A picture that cannot be saved is no reason to lose the game.
        def save(frame_buffer)
          @messages.puts "saved #{@screenshots.save(frame_buffer)}"
        rescue SystemCallError => error
          @messages.puts "the picture was not saved: #{ErrorSentence.reason(error)}"
        end

        def show(picture, text)
          draw(picture, text)
          @frame_rate.tick
          @pacing.wait
        end

        def draw(picture, text)
          ::Raylib.BeginDrawing
          ::Raylib.ClearBackground(::Raylib::BLACK)
          @picture.draw(picture, scale: @scale)
          write(text, line: 0) if text
          write_notice
          ::Raylib.EndDrawing
        end

        def write_notice
          notice = @notice.next_text
          return unless notice

          TextRows.of(notice, columns: columns_of_text).each.with_index(1) { |row, line| write(row, line:) }
        end

        def columns_of_text
          (width - (2 * TEXT_MARGIN)) / ::Raylib.MeasureText(WIDEST_LETTER * 10, TEXT_SIZE).fdiv(10).ceil
        end

        def text
          return 'paused' if @paused

          [@frame_rate, jit, *gaps].join(', ') if @rate_shown
        end

        # The one that is on now: it starts some frames after the game.
        def jit = Jit.running || 'no JIT'

        # Whoever plays hears them as crackles, and here learns that the computer was late.
        def gaps
          "gaps in the sound: #{@pacing.gaps}" if @sound && @pacing.gaps.positive?
        end

        def write(text, line:)
          ::Raylib.DrawText(text, TEXT_MARGIN, TEXT_MARGIN + (line * TEXT_SIZE), TEXT_SIZE, ::Raylib::GREEN)
        end
      end
    end
  end
end

require_relative 'window/gamepad'
require_relative 'window/input_names'
require_relative 'window/keyboard'
require_relative 'window/library'
require_relative 'window/picture'
require_relative 'window/scale'
require_relative 'window/sound_stream'

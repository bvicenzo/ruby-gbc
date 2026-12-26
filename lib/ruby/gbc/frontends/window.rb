# frozen_string_literal: true

require_relative 'config'
require_relative 'controls'
require_relative 'frame_pacing'
require_relative 'frame_rate'
require_relative 'jit'
require_relative 'notice'
require_relative 'sound_pacing'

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
        # As long as a frame.
        SILENCE = Array.new(SoundPacing::CHUNK_SIZE, 0).freeze

        # How many times larger than the console's the picture is.
        attr_reader :scale

        # `screenshots` answers `save(frame_buffer)`, and `messages` gets what there is to say to who plays. `sound` is
        # a SoundStream, or nil when nobody hears it. A window that is `hidden` is for the specs. Raises NotAvailable.
        def initialize(screenshots:, messages: $stdout, scale: Scale::DEFAULT, sound: nil, hidden: false)
          Library.load
          open_window(scale, hidden:)
          @screenshots = screenshots
          @messages = messages
          @state_slots = nil
          follow(Config.new)
          @notice = Notice.new
          @paused = false
          @quit = false
          @rate_shown = true
          @sound = sound
          @pacing = sound ? SoundPacing.new(stream: sound) : FramePacing.new
          @frame_rate = FrameRate.new
        end

        # From now on, the colours are as the screen of the Color shows them. Raises NotAvailable.
        def correct_colours = @picture.correct_colours

        # From now on the states can be asked for, with the Saves::StateSlots of the game.
        def keep_states_in(state_slots)
          @state_slots = state_slots
        end

        # From now on, the keys and the buttons of the gamepad are those of a Config.
        def follow(config)
          Gamepad.learn(config.gamepad_mappings) if config.gamepad_mappings
          @controls = Controls.new(Keyboard.new => config.keys, Gamepad.new => config.gamepad_buttons)
        end

        def closed? = @quit || ::Raylib.WindowShouldClose

        def paused? = @paused

        def buttons = @controls.buttons

        def play(samples) = @pacing.play(samples)

        # Shows the picture, does what was asked for with the keys or the gamepad, and waits for the time of the next
        # frame.
        def present(frame_buffer)
          # While it is paused the driver hands over no sound, so the card gets silence.
          @pacing.play(SILENCE) if @paused
          obey(frame_buffer)
          draw(frame_buffer)
          @frame_rate.tick
          @pacing.wait
        end

        def close
          @picture.close
          ::Raylib.CloseWindow
        end

        private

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
          monitor = ::Raylib.GetCurrentMonitor
          width = ::Raylib.GetMonitorWidth(monitor)
          height = ::Raylib.GetMonitorHeight(monitor)
          ::Raylib.CloseWindow

          Scale.fitting(wanted_scale, width:, height:)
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

        def obey(frame_buffer)
          @quit = true if @controls.asked?(:quit)
          @paused = !@paused if @controls.asked?(:pause)
          @rate_shown = !@rate_shown if @controls.asked?(:frame_rate)
          @sound&.toggle_mute if @controls.asked?(:mute)
          save(frame_buffer) if @controls.asked?(:screenshot)
          obey_about_states
        end

        # The picture of a state that is loaded comes in the next frame.
        def obey_about_states
          return unless @state_slots

          @notice.show(@state_slots.save) if @controls.asked?(:save_state)
          @notice.show(@state_slots.load) if @controls.asked?(:load_state)
          @notice.show(@state_slots.choose_previous) if @controls.asked?(:previous_slot)
          @notice.show(@state_slots.choose_next) if @controls.asked?(:next_slot)
        end

        # A picture that cannot be saved is no reason to lose the game.
        def save(frame_buffer)
          @messages.puts "saved #{@screenshots.save(frame_buffer)}"
        rescue SystemCallError => error
          @messages.puts "the picture was not saved: #{error.class.new.message}"
        end

        def draw(frame_buffer)
          ::Raylib.BeginDrawing
          ::Raylib.ClearBackground(::Raylib::BLACK)
          @picture.draw(frame_buffer, scale: @scale)
          write(text, line: 0) if text
          notice = @notice.next_text
          write(notice, line: 1) if notice
          ::Raylib.EndDrawing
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

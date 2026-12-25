# frozen_string_literal: true

require_relative 'frame_pacing'
require_relative 'frame_rate'
require_relative 'keyboard'

module Ruby
  module Gbc
    module Frontends
      # Plays in a window, with the keyboard, at the pace of the real console.
      class Window
        # There is no window to play in. The message says why.
        class NotAvailable < Gbc::Error; end

        TITLE = 'ruby-gbc'
        # Of the text over the picture, in pixels of the monitor.
        TEXT_MARGIN = 8
        TEXT_SIZE = 20

        # How many times larger than the console's the picture is.
        attr_reader :scale

        # `screenshots` answers `save(frame_buffer)`, and `messages` gets what there is to say to who plays. A window
        # that is `hidden` is for the specs. Raises NotAvailable.
        def initialize(screenshots:, messages: $stdout, scale: Scale::DEFAULT, pacing: nil, hidden: false)
          Library.load
          open_window(scale, hidden:)
          @screenshots = screenshots
          @messages = messages
          @paused = false
          @quit = false
          @rate_shown = false
          @pacing = pacing || FramePacing.new
          @frame_rate = FrameRate.new
        end

        def closed? = @quit || ::Raylib.WindowShouldClose

        def paused? = @paused

        def buttons = Keyboard.buttons { |key| ::Raylib.IsKeyDown(::Raylib.const_get(key)) }

        # Nobody hears the sound yet: plans/23-audio-output.md.
        def play(_samples) = nil

        # Shows the picture, does what the keys that were pressed ask for, and waits for the time of the next frame.
        def present(frame_buffer)
          obey_keys(frame_buffer)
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

        # raylib knows the size of the monitor only while a window is open, so this opens one that nobody sees. To change
        # its size would take longer: the system does that when it can, and the first pictures would come out small.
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

        def obey_keys(frame_buffer)
          @quit = true if pressed?(Keyboard::QUIT)
          @paused = !@paused if pressed?(Keyboard::PAUSE)
          @rate_shown = !@rate_shown if pressed?(Keyboard::FRAME_RATE)
          save(frame_buffer) if pressed?(Keyboard::SCREENSHOT)
        end

        # Since the last frame, however long it is held.
        def pressed?(key) = ::Raylib.IsKeyPressed(::Raylib.const_get(key))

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
          write(text) if text
          ::Raylib.EndDrawing
        end

        def text
          return 'paused' if @paused

          @frame_rate.to_s if @rate_shown
        end

        def write(text) = ::Raylib.DrawText(text, TEXT_MARGIN, TEXT_MARGIN, TEXT_SIZE, ::Raylib::GREEN)
      end
    end
  end
end

require_relative 'window/library'
require_relative 'window/picture'
require_relative 'window/scale'

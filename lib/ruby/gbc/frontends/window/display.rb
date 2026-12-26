# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      class Window
        # The window of the system: how large it is, whether it fills the monitor, and where the picture goes in it.
        # What raylib does with it is in the file of that name
        # (https://github.com/raysan5/raylib/blob/e9ada7551588220bfa2ad18e85a48e162b897138/src/platforms/rcore_desktop_glfw.c).
        class Display
          # How many times larger than the console's the picture is, when the window does not fill the monitor.
          attr_reader :scale

          # One of Fit::NAMES.
          attr_writer :fit

          # Opens it, but nobody sees it until `show`. Raises NotAvailable.
          def initialize(scale:)
            @fit = Fit::LARGEST
            @full_screen = false
            @scale = scale_of_monitor(scale)
            create(@scale)
          end

          def show = ::Raylib.ClearWindowState(::Raylib::FLAG_WINDOW_HIDDEN)

          # The largest scale that fits the monitor.
          def largest_scale = fitting(Scale::CHOICES.last)

          # The size of the window changes too, if the system lets it, and it goes to the middle of the monitor. One
          # that fills the monitor does that when it stops filling it.
          def scale=(wanted_scale)
            @scale = fitting(wanted_scale)
            take_size unless @full_screen
          end

          def full_screen? = @full_screen

          # Fills the monitor, with no border and no mouse pointer, or goes back to its size. When raylib finds no
          # monitor it only logs that, and the window stays as it was (its `ToggleBorderlessWindowed`).
          def full_screen=(wanted)
            return if wanted == @full_screen

            ::Raylib.ToggleBorderlessWindowed
            return unless ::Raylib.IsWindowState(::Raylib::FLAG_BORDERLESS_WINDOWED_MODE) == wanted

            @full_screen = wanted
            wanted ? fill_monitor : leave_monitor
          end

          # The Fit::Placement of the picture. The system has the last word on the size of a window, so this looks at
          # the one that it has now. `GetScreenWidth` would give the one that was asked for, even when the system
          # refused it (the `SetWindowSize` of raylib).
          def placement = Fit.place(@fit, width: ::Raylib.GetRenderWidth, height: ::Raylib.GetRenderHeight)

          def close = ::Raylib.CloseWindow

          private

          def fill_monitor
            @scale_before = @scale
            ::Raylib.HideCursor
          end

          # raylib brings back the size that the window had (its `ToggleBorderlessWindowed` too).
          def leave_monitor
            ::Raylib.ShowCursor
            take_size unless @scale == @scale_before
          end

          def take_size
            ::Raylib.SetWindowSize(width, height)
            go_to_the_middle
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

          # raylib knows the size of the monitor only while a window is open, so this opens one that nobody sees. To
          # change its size would take longer: the system does that when it can, and the first pictures would come out
          # small.
          def scale_of_monitor(wanted_scale)
            create(Scale::SMALLEST)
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

          # It is hidden, and raylib puts it in the middle of the monitor.
          def create(scale)
            ::Raylib.SetTraceLogLevel(::Raylib::LOG_ERROR)
            # raylib stops the program while its window is minimised, and then not even Ctrl+C ends it, unless it is
            # told to run always.
            ::Raylib.SetConfigFlags(::Raylib::FLAG_WINDOW_HIDDEN | ::Raylib::FLAG_WINDOW_ALWAYS_RUN)
            ::Raylib.InitWindow(Ppu::Picture::WIDTH * scale, Ppu::Picture::HEIGHT * scale, TITLE)
            raise NotAvailable, 'no window could be opened: is there a display?' unless ::Raylib.IsWindowReady

            # raylib would close the window at Escape by itself. We look at that key with the others.
            ::Raylib.SetExitKey(::Raylib::KEY_NULL)
          end
        end
      end
    end
  end
end

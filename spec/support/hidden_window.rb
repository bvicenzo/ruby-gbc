# frozen_string_literal: true

# A window that nobody sees, for the specs of what draws with raylib.
module HiddenWindow
  def self.open
    Ruby::Gbc::Frontends::Window::Library.load
    Raylib.SetTraceLogLevel(Raylib::LOG_NONE)
    Raylib.SetConfigFlags(Raylib::FLAG_WINDOW_HIDDEN)
    Raylib.InitWindow(160, 144, 'spec')
    yield
  ensure
    Raylib.CloseWindow
  end
end

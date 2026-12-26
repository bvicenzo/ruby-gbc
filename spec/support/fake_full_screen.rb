# frozen_string_literal: true

# The full screen of raylib as a window sees it, so that no example fills the monitor of who runs it. With `refusing`
# it stays as it was, as when raylib finds no monitor.
class FakeFullScreen
  def initialize(refusing: false)
    @refusing = refusing
    @on = false
  end

  # `ToggleBorderlessWindowed`.
  def toggle
    @on = !@on unless @refusing
  end

  # `IsWindowState`.
  def state?(flag) = flag == Raylib::FLAG_BORDERLESS_WINDOWED_MODE && @on
end

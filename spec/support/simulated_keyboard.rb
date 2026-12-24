# frozen_string_literal: true

# Holds and releases keys in raylib itself, as if they came from the system
# (https://github.com/raysan5/raylib/blob/master/src/rcore.c, PlayAutomationEvent). It needs a window that is open.
module SimulatedKeyboard
  # The numbers of raylib's AutomationEventType.
  KEY_UP = 1
  KEY_DOWN = 2

  def self.hold(key) = play(KEY_DOWN, key)

  def self.release(key) = play(KEY_UP, key)

  def self.play(type, key)
    event = Raylib::AutomationEvent.new
    event[:type] = type
    event[:params][0] = Raylib.const_get(key)
    Raylib.PlayAutomationEvent(event)
  end
  private_class_method :play
end

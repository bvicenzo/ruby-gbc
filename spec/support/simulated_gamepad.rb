# frozen_string_literal: true

# Connects a gamepad to raylib itself, and holds its buttons, as if they came from the system
# (https://github.com/raysan5/raylib/blob/master/src/rcore.c, PlayAutomationEvent). It needs a window that is open.
module SimulatedGamepad
  # The numbers of raylib's AutomationEventType.
  CONNECT = 9
  DISCONNECT = 10
  BUTTON_UP = 11
  BUTTON_DOWN = 12
  AXIS_MOTION = 13

  # raylib keeps an axis as a number of this size, for the whole way.
  WHOLE_WAY = 32_768.0

  def self.connect(number = 0) = play(CONNECT, number)

  def self.disconnect = play(DISCONNECT, 0)

  def self.hold(button, number: 0) = play(BUTTON_DOWN, number, Raylib.const_get(button))

  def self.release(button) = play(BUTTON_UP, 0, Raylib.const_get(button))

  # From -1.0 to 1.0.
  def self.push_stick(axis, distance)
    play(AXIS_MOTION, 0, Raylib.const_get(axis), (distance * WHOLE_WAY).round)
  end

  def self.play(type, *params)
    event = Raylib::AutomationEvent.new
    event[:type] = type
    params.each_with_index { |param, place| event[:params][place] = param }
    Raylib.PlayAutomationEvent(event)
  end
  private_class_method :play
end

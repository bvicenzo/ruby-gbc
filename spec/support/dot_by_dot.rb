# frozen_string_literal: true

# Makes a line drawer draw each dot by itself, with no leaps. This is the way that defines what is right
# (docs/architecture.md, Rendering), for the specs that compare the leaps with it.
module DotByDot
  # Gives the renderer itself, whose lines are drawn like that from here on.
  def self.make(renderer)
    renderer.instance_variable_get(:@line_drawer).extend(self)

    renderer
  end

  private

  def draw(_dot) = draw_dot

  def leap_to_first_tile(_dot) = nil
end

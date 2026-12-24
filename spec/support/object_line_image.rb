# frozen_string_literal: true

# The objects of a line: one, with all its pixels of the colour number 1, or none.
module ObjectLineImage
  ALL_OF_COLOUR_1 = 0b01_01_01_01_01_01_01_01

  def self.with_no_object = Ruby::Gbc::Ppu::ObjectLine.new

  def self.with_one_object(column:, attributes: 0)
    with_no_object.tap do |object_line|
      object_line.lay(column + Ruby::Gbc::Ppu::ObjectLine::COLUMNS_BEFORE_SCREEN, ALL_OF_COLOUR_1, attributes)
    end
  end
end

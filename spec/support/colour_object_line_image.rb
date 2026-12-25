# frozen_string_literal: true

# As `ObjectLineImage`, in CGB mode.
module ColourObjectLineImage
  def self.with_no_object = Ruby::Gbc::Cgb::ObjectLine.new

  def self.with_one_object(column:, attributes: 0)
    with_no_object.tap do |object_line|
      pixel = column + Ruby::Gbc::Cgb::ObjectLine::COLUMNS_BEFORE_SCREEN
      object_line.lay(pixel, ObjectLineImage::ALL_OF_COLOUR_1, attributes, 0)
    end
  end
end

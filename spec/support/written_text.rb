# frozen_string_literal: true

# Reads the text of a menu from its picture, in 18 rows of 20 letters, with no spaces at the end. A cell with something
# that is no letter, such as a part of a preview, is a space.
module WrittenText
  CELL_SIZE = 8
  WIDTH = 160

  # By the number of the row.
  def self.rows_of(picture)
    lines = picture.each_slice(WIDTH).to_a
    rows = lines.each_slice(CELL_SIZE).map do |cell_lines|
      Array.new(WIDTH / CELL_SIZE) { |column| letter_in(cell_lines.map { |line| line[column * CELL_SIZE, CELL_SIZE] }) }
    end

    rows.each_with_index.to_h { |letters, row| [row, letters.join.rstrip] }
  end

  # The first column and the last row of a cell are never of a letter, and so have the background.
  def self.letter_in(cell)
    background = Ruby::Gbc::Frontends::Screens::Colours::BACKGROUND
    pixels = cell.first(7).map { |line| line[1, 5].map { |colour| colour == background ? '.' : '#' }.join }

    Ruby::Gbc::Frontends::Screens::PixelFont::GLYPH_ROWS.key(pixels) || ' '
  end
  private_class_method :letter_in
end

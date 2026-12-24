# frozen_string_literal: true

# A frame buffer with digits at its top left corner, black on white, as Gambatte's ROMs draw them.
module ScreenOfDigits
  def self.with(digits)
    screen = Array.new(160 * 144, 0x7FFF)
    digits.each_char.with_index do |digit, place|
      TestRoms::ScreenText::DIGITS.key(digit).each_with_index do |row, line|
        8.times { |column| screen[(line * 160) + (place * 8) + column] = 0 if row[7 - column] == 1 }
      end
    end

    screen
  end
end

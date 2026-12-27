# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/screens'

RSpec.describe Ruby::Gbc::Frontends::Screens::Zoom do
  describe '.twice' do
    it 'has each pixel of the console as a square of four' do
      picture = [1, 2, *([0] * 158), 3, *([0] * 22_879)]
      rows = described_class.twice(picture).each_slice(320).to_a

      expect(rows.map { |row| row.first(4) })
        .to eq([[1, 1, 2, 2], [1, 1, 2, 2], [3, 3, 0, 0], [3, 3, 0, 0], *([[0] * 4] * 284)])
    end
  end
end

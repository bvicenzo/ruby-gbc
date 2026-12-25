# frozen_string_literal: true

# https://gbdev.io/pandocs/OAM.html. X is the column of the screen plus 8. In a pixel, the two lowest bits are the colour
# number, the three above are the palette, the next says that the background goes over it, and the address of the object
# in OAM is above them all.
RSpec.describe Ruby::Gbc::Cgb::ObjectLine do
  describe '#lay' do
    subject(:object_line) { described_class.new }

    it 'has the colour numbers in the columns of the object, and nothing in the others', :aggregate_failures do
      object_line.lay(8 + 20, 0b00_01_10_11_11_10_01_01, 0, 0)

      expect(object_line).not_to be_empty
      expect(object_line).not_to be_free(20)
      expect(object_line.pixels[8 + 18, 12]).to eq([0, 0, 0, 1, 2, 3, 3, 2, 1, 1, 0, 0])
    end

    it 'has them from the last to the first when the object is flipped from side to side' do
      object_line.lay(8, 0b00_01_10_11_11_10_01_01, 0b0010_0000, 0)

      expect(object_line.pixels[8, 8]).to eq([1, 1, 2, 3, 3, 2, 1, 0])
    end

    it 'says in each pixel that is not transparent which of the 8 palettes it is' do
      object_line.lay(8, 0b01_00_01_00_01_00_01_00, 0b0000_0111, 0)

      expect(object_line.pixels[8, 8]).to eq([0b1_1101, 0] * 4)
    end

    it 'says in each of them that the background goes over the object' do
      object_line.lay(8, 0b01_00_01_00_01_00_01_00, 0b1000_0000, 0)

      expect(object_line.pixels[8, 8]).to eq([0b10_0001, 0] * 4)
    end

    # https://gbdev.io/pandocs/OAM.html#drawing-priority: "In CGB mode, only the object's location in OAM determines its
    # priority."
    it 'keeps in front the object that is first in OAM, whichever came first', :aggregate_failures do
      object_line.lay(8, 0b10_00_10_00_10_00_10_00, 0, 8)
      object_line.lay(12, 0b01_01_01_01_01_01_01_01, 0, 4)
      object_line.lay(12, 0b11_11_11_11_11_11_11_11, 0, 12)

      expect(object_line.pixels[8, 12].map { |pixel| pixel & 0b11 }).to eq([2, 0, 2, 0, 1, 1, 1, 1, 1, 1, 1, 1])
    end

    it 'creates no object of Ruby' do
      expect { object_line.lay(8, 0b00_01_10_11_11_10_01_01, 0, 0) }.to allocate_nothing
    end
  end
end

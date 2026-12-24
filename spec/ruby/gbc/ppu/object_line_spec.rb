# frozen_string_literal: true

# https://gbdev.io/pandocs/OAM.html. X is the column of the screen plus 8, so the column 0 of the screen is the pixel 8.
# In a pixel, the two lowest bits are the colour number, the next is the palette, and the next says that the background
# goes over it. A row has 2 bits for each pixel; the one here has the colour numbers 0, 1, 2, 3, 3, 2, 1, 1.
RSpec.describe Ruby::Gbc::Ppu::ObjectLine do
  describe '#lay' do
    subject(:object_line) { described_class.new }

    it 'has the colour numbers in the columns of the object, and nothing in the others', :aggregate_failures do
      object_line.lay(8 + 20, 0b00_01_10_11_11_10_01_01, 0)

      expect(object_line).not_to be_empty
      expect(object_line.pixels[8 + 18, 12]).to eq([0, 0, 0, 1, 2, 3, 3, 2, 1, 1, 0, 0])
    end

    it 'has them from the last to the first when the object is flipped from side to side' do
      object_line.lay(8, 0b00_01_10_11_11_10_01_01, 0b0010_0000)

      expect(object_line.pixels[8, 8]).to eq([1, 1, 2, 3, 3, 2, 1, 0])
    end

    it 'says which palette it is in each pixel that is not transparent' do
      object_line.lay(8, 0b01_00_01_00_01_00_01_00, 0b0001_0000)

      expect(object_line.pixels[8, 8]).to eq([0b0101, 0] * 4)
    end

    it 'says in each of them that the background goes over the object' do
      object_line.lay(8, 0b01_00_01_00_01_00_01_00, 0b1000_0000)

      expect(object_line.pixels[8, 8]).to eq([0b1001, 0] * 4)
    end

    # https://gbdev.io/pandocs/OAM.html#drawing-priority: the leftmost comes first.
    it 'keeps in front the object that came first, and shows the other through its transparent pixels' do
      object_line.lay(8, 0b10_00_10_00_10_00_10_00, 0)
      object_line.lay(12, 0b01_01_01_01_01_01_01_01, 0)

      expect(object_line.pixels[8, 12]).to eq([2, 0, 2, 0, 2, 1, 2, 1, 1, 1, 1, 1])
    end

    # https://gbdev.io/pandocs/OAM.html#interaction-with-bg-over-obj-flag
    it 'hides an object under one that is behind the background' do
      object_line.lay(8, 0b01_01_01_01_01_01_01_01, 0b1000_0000)
      object_line.lay(8, 0b10_10_10_10_10_10_10_10, 0)

      expect(object_line.pixels[8, 8]).to all(eq(0b1001))
    end

    it 'has the part that is on the screen of an object that goes over a side', :aggregate_failures do
      object_line.lay(3, 0b00_01_10_11_11_10_01_01, 0)
      object_line.lay(167, 0b01_01_01_01_01_01_01_01, 0)

      expect(object_line.pixels[8, 4]).to eq([2, 1, 1, 0])
      expect(object_line.pixels[8 + 158, 2]).to eq([0, 1])
    end

    it 'creates no object of Ruby' do
      expect { object_line.lay(8, 0b00_01_10_11_11_10_01_01, 0) }.to allocate_nothing
    end
  end

  describe '#clear' do
    subject(:object_line) { described_class.new }

    before { object_line.lay(8 + 20, 0b01_01_01_01_01_01_01_01, 0) }

    it 'leaves nothing of what was there', :aggregate_failures do
      object_line.clear

      expect(object_line).to be_empty.and have_attributes(pixels: all(eq(0)))
      expect(object_line).to be_free(20)
    end
  end

  # The object is in the columns 20 to 27.
  describe '#free?' do
    subject(:object_line) { described_class.new }

    before { object_line.lay(8 + 20, 0b01_01_01_01_01_01_01_01, 0) }

    it 'says no for the 8 columns from each that has it, or that comes up to it', :aggregate_failures do
      expect(object_line).not_to be_free(13)
      expect(object_line).not_to be_free(20)
      expect(object_line).not_to be_free(27)
    end

    it 'says yes for the 8 columns from each that is far from it', :aggregate_failures do
      expect(object_line).to be_free(0)
      expect(object_line).to be_free(8)
      expect(object_line).to be_free(32)
      expect(object_line).to be_free(152)
    end
  end
end

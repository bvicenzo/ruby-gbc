# frozen_string_literal: true

RSpec.describe Ruby::Gbc::Ppu::Picture do
  # https://gbdev.io/pandocs/Palettes.html#ff47--bgp-non-cgb-mode-only-bg-palette-data
  describe '#background_palette=' do
    subject(:picture) { described_class.new(shades: [10, 11, 12, 13]) }

    it 'gives a shade to each colour number, from the lowest bits up' do
      picture.background_palette = 0b11_00_01_10

      expect(picture.background_colours).to eq([12, 11, 10, 13])
    end

    # The renderer keeps the list for itself.
    it 'changes the same list' do
      expect { picture.background_palette = 0b11_00_01_10 }.not_to(change { picture.background_colours.object_id })
    end
  end

  # https://gbdev.io/pandocs/Palettes.html#ff48ff49--obp0-obp1-non-cgb-mode-only-obj-palette-0-1-data
  describe '#change_object_palette' do
    subject(:picture) { described_class.new(shades: [10, 11, 12, 13]) }

    it 'gives a shade to each colour number of that palette, after those of the one before', :aggregate_failures do
      picture.change_object_palette(0, 0b11_00_01_10)
      picture.change_object_palette(1, 0b00_01_10_11)

      expect(picture.object_colours).to eq([12, 11, 10, 13, 13, 12, 11, 10])
    end

    # The renderer keeps the list for itself.
    it 'changes the same list' do
      expect { picture.change_object_palette(0, 0b11_00_01_10) }.not_to(change { picture.object_colours.object_id })
    end
  end

  describe '#complete' do
    subject(:picture) { described_class.new(shades: [10, 11, 12, 13]) }

    it 'shows the frame that was being drawn' do
      picture.drawn_frame[5] = 12

      expect { picture.complete }.to change { picture.frame_buffer[5] }.from(10).to(12)
    end

    it 'leaves it as it is while the next one is drawn' do
      picture.drawn_frame[5] = 12
      picture.complete
      picture.drawn_frame[5] = 13

      expect(picture.frame_buffer[5]).to eq(12)
    end

    it('has a colour for each pixel of the screen') { expect(picture.frame_buffer.size).to eq(160 * 144) }
  end

  # https://gbdev.io/pandocs/LCDC.html#lcdc7--lcd-enable
  describe '#complete_blank' do
    subject(:picture) { described_class.new(shades: [10, 11, 12, 13]) }

    it 'shows a frame that is all white' do
      picture.drawn_frame[5] = 12
      picture.complete_blank

      expect(picture.frame_buffer).to all(eq(10)).and have_attributes(size: 160 * 144)
    end
  end
end

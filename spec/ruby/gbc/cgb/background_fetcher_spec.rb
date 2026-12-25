# frozen_string_literal: true

# On the Color each tile of a map has a byte of attributes, at the same address of the second bank of video RAM
# (https://gbdev.io/pandocs/Tile_Maps.html#bg-map-attributes-cgb-mode-only).
RSpec.describe Ruby::Gbc::Cgb::BackgroundFetcher do
  # The tile 1 of the first bank has the colour number 1 in the first pixel of its first row, and the same tile of the
  # second bank has the 2. The attributes are those of the first tile of the background.
  describe '#fetch_row' do
    subject(:fetcher) do
      described_class.new(
        VideoMemoryImage.with_banks(
          { 0x8010 => [0x80, 0x00], 0x9800 => [1] },
          { 0x8010 => [0x00, 0x80], 0x9800 => [attributes] }
        )
      )
    end

    context 'when all the attributes are off' do
      let(:attributes) { 0b0000_0000 }

      it 'reads the tile of the first bank, as it is', :aggregate_failures do
        expect { fetcher.fetch_row(0, -7) }.to change(fetcher, :row).to(0b01_00_00_00_00_00_00_00)
        expect(fetcher.attributes).to eq(0)
      end
    end

    context 'when the bit of the bank is on' do
      let(:attributes) { 0b0000_1000 }

      it 'reads the tile of the second bank' do
        fetcher.fetch_row(0, -7)

        expect(fetcher.row).to eq(0b10_00_00_00_00_00_00_00)
      end
    end

    context 'when the bit of the horizontal flip is on' do
      let(:attributes) { 0b0010_0000 }

      it 'has the leftmost pixel in the last place' do
        fetcher.fetch_row(0, -7)

        expect(fetcher.row).to eq(0b00_00_00_00_00_00_00_01)
      end
    end

    context 'when the bit of the vertical flip is on' do
      let(:attributes) { 0b0100_0000 }

      it 'has the first row in the last place', :aggregate_failures do
        expect { fetcher.fetch_row(7, -7) }.to change(fetcher, :row).to(0b01_00_00_00_00_00_00_00)
        expect { fetcher.fetch_row(0, -7) }.to change(fetcher, :row).to(0)
      end
    end

    context 'when the bits that are not of the tile are on' do
      let(:attributes) { 0b1000_0111 }

      it 'reads the tile as it is, and tells the attributes', :aggregate_failures do
        expect { fetcher.fetch_row(0, -7) }.to change(fetcher, :row).to(0b01_00_00_00_00_00_00_00)
        expect(fetcher.attributes).to eq(0b1000_0111)
      end
    end

    context 'when the next tile has other attributes' do
      let(:attributes) { 0b0110_1111 }

      it 'reads each with its own', :aggregate_failures do
        expect { fetcher.fetch_row(7, -7) }.to change(fetcher, :row).to(0b00_00_00_00_00_00_00_10)
        expect { fetcher.fetch_row(0, 1) }.to change(fetcher, :attributes).to(0).and change(fetcher, :row).to(0)
      end
    end
  end

  describe '#show_window' do
    context 'when the map of the window has attributes' do
      subject(:fetcher) do
        described_class.new(
          VideoMemoryImage.with_banks({ 0x8010 => [0x80, 0x00], 0x9C00 => [1] }, { 0x9C00 => [0b0010_0101] }),
          control: 0b0111_0000
        )
      end

      it 'uses them', :aggregate_failures do
        fetcher.show_window(0)

        expect { fetcher.fetch_row(0, 20) }.to change(fetcher, :row).to(0b00_00_00_00_00_00_00_01)
        expect(fetcher.attributes).to eq(0b0010_0101)
      end
    end
  end

  # The three reads of a tile, 2 dots apart.
  describe '#fetch_high' do
    subject(:fetcher) do
      described_class.new(
        VideoMemoryImage.with_banks({ 0x9800 => [1] }, { 0x8010 => [0x80, 0x80], 0x9800 => [0b0010_1000] })
      )
    end

    it 'joins the two bytes, read as the attributes say' do
      fetcher.fetch_tile(0, -7)
      fetcher.fetch_low(0)
      fetcher.fetch_high(0)

      expect(fetcher.row).to eq(0b00_00_00_00_00_00_00_11)
    end
  end

  # In the dot in which the bit 4 of LCDC, TILE_SEL, changes, a read of a tile goes wrong. Mealybug's
  # `m3_lcdc_tile_sel_change` and `m3_lcdc_tile_sel_win_change`, and their notes, are the source
  # (https://github.com/mattcurrie/mealybug-tearoom-tests/blob/master/the-comprehensive-game-boy-ppu-documentation.md).
  describe '#coming_control=' do
    context 'when the bit goes off' do
      context 'but the tile is one that both ways of counting have' do
        subject(:fetcher) do
          described_class.new(
            VideoMemoryImage.with_banks({ 0x8800 => [0x0F, 0x00], 0x9800 => [128] }, {}),
            control: 0b0001_0000
          )
        end

        before { fetcher.fetch_tile(0, -7) }

        it 'reads the byte' do
          fetcher.coming_control = 0b0000_0000
          fetcher.fetch_low(0)
          fetcher.control = 0b0000_0000
          fetcher.fetch_high(0)

          expect(fetcher.row).to eq(0b00_00_00_00_01_01_01_01)
        end
      end

      context 'and the tile is one that changes' do
        subject(:fetcher) do
          described_class.new(
            VideoMemoryImage.with_banks({ 0x8010 => [0xFF, 0x00], 0x9800 => [1] }, {}),
            control: 0b0001_0000
          )
        end

        before { fetcher.fetch_tile(0, -7) }

        it 'reads the number of the tile instead of the byte' do
          fetcher.coming_control = 0b0000_0000
          fetcher.fetch_low(0)
          fetcher.control = 0b0000_0000
          fetcher.fetch_high(0)

          expect(fetcher.row).to eq(0b00_00_00_00_00_00_00_01)
        end
      end
    end

    context 'when the bit goes on' do
      subject(:fetcher) do
        described_class.new(
          VideoMemoryImage.with_banks({ 0x8010 => [0xFF, 0x00], 0x9010 => [0xFF, 0x00], 0x9800 => [1] }, {}),
          control: 0b0000_0000
        )
      end

      before { fetcher.fetch_tile(0, -7) }

      context 'and the last byte in the way is of an object' do
        it 'reads that byte again' do
          fetcher.last_byte = 0b0000_0011
          fetcher.coming_control = 0b0001_0000
          fetcher.fetch_low(0)
          fetcher.control = 0b0001_0000
          fetcher.fetch_high(0)

          expect(fetcher.row).to eq(0b00_00_00_00_00_00_01_01)
        end
      end

      # It was the 0xFF that the number of the tile took the place of.
      context 'and the last byte in the way is of a read that went wrong' do
        it 'reads that byte again' do
          fetcher.control = 0b0001_0000
          fetcher.coming_control = 0b0000_0000
          fetcher.fetch_low(0)
          fetcher.control = 0b0000_0000
          fetcher.coming_control = 0b0001_0000
          fetcher.fetch_high(0)

          expect(fetcher.row).to eq(0b10_10_10_10_10_10_10_11)
        end
      end
    end

    context 'when the bit stays as it is' do
      subject(:fetcher) do
        described_class.new(
          VideoMemoryImage.with_banks({ 0x8010 => [0xFF, 0x00], 0x9800 => [1] }, {}),
          control: 0b0001_0000
        )
      end

      before { fetcher.fetch_tile(0, -7) }

      it 'reads the byte' do
        fetcher.coming_control = 0b0001_1000
        fetcher.fetch_low(0)
        fetcher.fetch_high(0)

        expect(fetcher.row).to eq(0b01_01_01_01_01_01_01_01)
      end
    end
  end
end

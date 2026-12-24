# frozen_string_literal: true

# A row of a tile is one Integer with 2 bits for each pixel, the leftmost at the top.
# https://gbdev.io/pandocs/Tile_Data.html and https://gbdev.io/pandocs/pixel_fifo.html#fifo-pixel-fetcher
RSpec.describe Ruby::Gbc::Ppu::BackgroundFetcher do
  describe '#fetch_row' do
    context 'when a tile has the example of Pan Docs in its first row' do
      subject(:fetcher) { described_class.new(VideoMemoryImage.with(0x8000 => [0x3C, 0x7E, 0xFF, 0x00])) }

      it 'joins the two bytes into the colour number of each pixel' do
        fetcher.fetch_row(0, -7)

        expect(fetcher.row).to eq(0b00_10_11_11_11_11_10_00)
      end

      it 'takes the next two bytes in the next line' do
        fetcher.fetch_row(1, -7)

        expect(fetcher.row).to eq(0b01_01_01_01_01_01_01_01)
      end
    end

    # The tiles are of one colour number each: 1, 2 and 3.
    context 'when the map has a tile in the last column, and another in the first' do
      subject(:fetcher) do
        tiles = VideoMemoryImage.tile(0xFF, 0x00) + VideoMemoryImage.tile(0x00, 0xFF)

        described_class.new(VideoMemoryImage.with(0x8010 => tiles, 0x981F => [1], 0x9800 => [2]), scroll_x: 31 * 8)
      end

      it 'starts at the column that SCX says' do
        fetcher.fetch_row(0, -7)

        expect(fetcher.row).to eq(0b01_01_01_01_01_01_01_01)
      end

      it 'goes on at the first column after the last' do
        fetcher.fetch_row(0, 1)

        expect(fetcher.row).to eq(0b10_10_10_10_10_10_10_10)
      end
    end

    context 'when SCX has a fine part' do
      subject(:fetcher) { described_class.new(VideoMemoryImage.stripes, scroll_x: (2 * 8) + 7) }

      it 'does not count it while the first pixels are dropped' do
        fetcher.fetch_row(0, -15)

        expect(fetcher.row).to eq(0b10_10_10_10_10_10_10_10)
      end

      it 'counts it with the column of the pixel after that' do
        fetcher.fetch_row(0, -6)

        expect(fetcher.row).to eq(0b11_11_11_11_11_11_11_11)
      end
    end

    context 'when the map has a tile in the last row, and another in the first' do
      subject(:fetcher) do
        tiles = VideoMemoryImage.tile(0xFF, 0x00) + VideoMemoryImage.tile(0x00, 0xFF)

        described_class.new(VideoMemoryImage.with(0x8010 => tiles, 0x9BE0 => [1], 0x9800 => [2]), scroll_y: 255)
      end

      it 'starts at the row that SCY says' do
        fetcher.fetch_row(0, -7)

        expect(fetcher.row).to eq(0b01_01_01_01_01_01_01_01)
      end

      it 'goes on at the first row after the last' do
        fetcher.fetch_row(1, -7)

        expect(fetcher.row).to eq(0b10_10_10_10_10_10_10_10)
      end
    end
  end

  describe '#control=' do
    # https://gbdev.io/pandocs/LCDC.html#lcdc3--bg-tile-map-area
    context 'when the bit of the map changes' do
      subject(:fetcher) do
        tiles = VideoMemoryImage.tile(0xFF, 0x00) + VideoMemoryImage.tile(0x00, 0xFF)

        described_class.new(VideoMemoryImage.with(0x8010 => tiles, 0x9800 => [1], 0x9C00 => [2]))
      end

      it 'reads the first map without it' do
        fetcher.control = 0b0001_0000
        fetcher.fetch_row(0, -7)

        expect(fetcher.row).to eq(0b01_01_01_01_01_01_01_01)
      end

      it 'reads the second with it' do
        fetcher.control = 0b0001_1000
        fetcher.fetch_row(0, -7)

        expect(fetcher.row).to eq(0b10_10_10_10_10_10_10_10)
      end
    end

    # https://gbdev.io/pandocs/LCDC.html#lcdc4--bg-and-window-tile-data-area
    context 'when the bit of the tiles is on' do
      subject(:fetcher) do
        video_bytes = VideoMemoryImage.with(0x87F0 => [0xFF, 0x00], 0x8800 => [0x00, 0xFF], 0x9800 => [127, 128])

        described_class.new(video_bytes, control: 0b0001_0000)
      end

      it 'counts the tiles from $8000', :aggregate_failures do
        expect { fetcher.fetch_row(0, -7) }.to change(fetcher, :row).to(0b01_01_01_01_01_01_01_01)
        expect { fetcher.fetch_row(0, 1) }.to change(fetcher, :row).to(0b10_10_10_10_10_10_10_10)
      end
    end

    context 'when the bit of the tiles is off' do
      subject(:fetcher) do
        video_bytes = VideoMemoryImage.with(0x97F0 => [0xFF, 0x00], 0x8800 => [0x00, 0xFF], 0x9800 => [127, 128])

        described_class.new(video_bytes, control: 0b0000_0000)
      end

      it 'counts the first 128 from $9000, and the others from $8800', :aggregate_failures do
        expect { fetcher.fetch_row(0, -7) }.to change(fetcher, :row).to(0b01_01_01_01_01_01_01_01)
        expect { fetcher.fetch_row(0, 1) }.to change(fetcher, :row).to(0b10_10_10_10_10_10_10_10)
      end
    end
  end

  # The three reads of a tile, 2 dots apart, each with the registers of its moment
  # (https://gbdev.io/pandocs/Scrolling.html#mid-frame-behavior).
  describe '#fetch_high' do
    subject(:fetcher) do
      described_class.new(VideoMemoryImage.with(0x8000 => [0xFF, 0x00, 0x00, 0xFF]))
    end

    it 'uses the row of its own moment, which may not be that of the low byte' do
      fetcher.fetch_tile(0, -7)
      fetcher.fetch_low(0)
      fetcher.scroll_y = 1
      fetcher.fetch_high(0)

      expect(fetcher.row).to eq(0b11_11_11_11_11_11_11_11)
    end
  end
end

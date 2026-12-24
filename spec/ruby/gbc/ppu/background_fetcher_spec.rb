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

  # https://gbdev.io/pandocs/Window.html. The tiles are of one colour number each, and the background has only the 3.
  describe '#show_window' do
    context 'when the window is on' do
      subject(:fetcher) do
        tiles = VideoMemoryImage.tile(0xFF, 0x00) + VideoMemoryImage.tile(0x00, 0xFF)
        video_bytes = VideoMemoryImage.with(0x8000 => [0xFF] * 16, 0x8010 => tiles, 0x9840 => [1, 2], 0x985F => [2])

        described_class.new(video_bytes, scroll_x: 50, scroll_y: 60, control: 0b0011_0000)
      end

      it 'reads the first two tiles of that row, whatever the line and the scroll', :aggregate_failures do
        fetcher.show_window(16)

        expect { fetcher.fetch_row(100, 20) }.to change(fetcher, :row).to(0b01_01_01_01_01_01_01_01)
        expect { fetcher.fetch_row(100, 28) }.to change(fetcher, :row).to(0b10_10_10_10_10_10_10_10)
      end

      it 'starts at another tile when it is given' do
        fetcher.show_window(16, tile: 1)
        fetcher.fetch_row(100, 20)

        expect(fetcher.row).to eq(0b10_10_10_10_10_10_10_10)
      end

      it 'goes on at the first tile of the row after the last', :aggregate_failures do
        fetcher.show_window(16, tile: 31)

        expect { fetcher.fetch_row(100, 20) }.to change(fetcher, :row).to(0b10_10_10_10_10_10_10_10)
        expect { fetcher.fetch_row(100, 28) }.to change(fetcher, :row).to(0b01_01_01_01_01_01_01_01)
      end
    end

    context 'when the row is not the first of its tiles' do
      subject(:fetcher) do
        video_bytes = VideoMemoryImage.with(0x8000 => ([0] * 10) + [0xFF, 0x00])

        described_class.new(video_bytes, scroll_y: 1, control: 0b0011_0000)
      end

      it 'reads that row of the tile, whatever the scroll' do
        fetcher.show_window(5)
        fetcher.fetch_row(0, 20)

        expect(fetcher.row).to eq(0b01_01_01_01_01_01_01_01)
      end
    end

    # https://gbdev.io/pandocs/LCDC.html#lcdc6--window-tile-map-area
    context 'when the bit of the map of the window is on' do
      subject(:fetcher) do
        video_bytes = VideoMemoryImage.with(0x8010 => VideoMemoryImage.tile(0xFF, 0x00), 0x9C00 => [1])

        described_class.new(video_bytes, control: 0b0111_0000)
      end

      it 'reads the second map' do
        fetcher.show_window(0)
        fetcher.fetch_row(0, 20)

        expect(fetcher.row).to eq(0b01_01_01_01_01_01_01_01)
      end
    end

    # The map has the tile 1 in the first place, which is where the window starts, and the tile 0 in the others.
    context 'when the window goes off after it started' do
      subject(:fetcher) do
        video_bytes = VideoMemoryImage.with(0x8010 => VideoMemoryImage.tile(0xFF, 0x00), 0x9800 => [1])

        described_class.new(video_bytes, control: 0b0011_0000)
      end

      before { fetcher.show_window(0) }

      it 'reads the background from the next tile on, even if the window is on again later', :aggregate_failures do
        fetcher.control = 0b0001_0000

        expect { fetcher.fetch_tile(0, 20) }.to change(fetcher, :window?).from(true).to(false)

        fetcher.control = 0b0011_0000

        expect { fetcher.fetch_tile(0, 28) }.not_to change(fetcher, :window?)
      end

      it 'goes on with the window if it is on again before the next tile' do
        fetcher.control = 0b0001_0000
        fetcher.control = 0b0011_0000

        expect { fetcher.fetch_tile(0, 20) }.not_to change(fetcher, :window?).from(true)
      end
    end
  end

  describe '#show_background' do
    subject(:fetcher) do
      video_bytes = VideoMemoryImage.with(0x8010 => VideoMemoryImage.tile(0xFF, 0x00), 0x9800 => [1])

      described_class.new(video_bytes, control: 0b0011_0000)
    end

    before { fetcher.show_window(0) }

    it 'reads the background again' do
      fetcher.show_background
      fetcher.fetch_row(0, 20)

      expect(fetcher.row).to eq(0)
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

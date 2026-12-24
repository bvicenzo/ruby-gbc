# frozen_string_literal: true

# The dots are those of plan 10 and plan 11: the line starts at dot 0, mode 3 at 84, the first tile is read at 86, and
# the first pixel comes out at 94.
# The shades here are the numbers 0 to 3, and the screen has stripes of 8 pixels: white, light, dark, black, and again.
RSpec.describe Ruby::Gbc::Ppu::Renderer do
  # https://gbdev.io/pandocs/pixel_fifo.html#fifo-pixel-fetcher
  describe '#catch_up' do
    context 'when no frame started' do
      subject(:renderer) { described_class.new(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.stripes) }

      it('draws nothing') { expect { renderer.catch_up(70_224) }.not_to(change { picture.drawn_frame.sum }) }
    end

    context 'when a frame started' do
      subject(:renderer) { described_class.new(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.stripes) }

      before { renderer.start(1000) }

      it 'draws the pixel of the column 8 at the dot 102 of the line, and not before', :aggregate_failures do
        expect { renderer.catch_up(1000 + 102) }.not_to(change { picture.drawn_frame[8] })
        expect { renderer.catch_up(1000 + 103) }.to change { picture.drawn_frame[8] }.from(0).to(1)
      end

      it 'draws the whole line, tile after tile' do
        renderer.catch_up(1000 + 254)

        expect(picture.drawn_frame.first(160)).to eq((([0] * 8) + ([1] * 8) + ([2] * 8) + ([3] * 8)) * 5)
      end

      it 'does not start the next line before its time', :aggregate_failures do
        expect { renderer.catch_up(1000 + 456 + 102) }.not_to(change { picture.drawn_frame[160 + 8] })
        expect { renderer.catch_up(1000 + 456 + 103) }.to change { picture.drawn_frame[160 + 8] }.from(0).to(1)
      end

      it 'draws the 144 lines' do
        renderer.catch_up(1000 + (144 * 456))

        expect(picture.drawn_frame.each_slice(160).map(&:sum)).to eq([240] * 144)
      end

      # The first line of the next frame, 70 224 dots after that of this one.
      it 'goes on with the next frame, after VBlank' do
        renderer.catch_up(1000 + (144 * 456))
        picture.complete

        expect { renderer.catch_up(1000 + 70_224 + 103) }.to change { picture.drawn_frame.sum }.from(0).to(1)
      end

      # Each call has a frame of its own to draw.
      it 'creates no object, a tile at a time' do
        dot = 1000

        expect { renderer.catch_up(dot += 70_224) }.to allocate_nothing
      end

      it 'creates no object, dot by dot' do
        dot = 1000

        expect { 456.times { renderer.catch_up(dot += 1) } }.to allocate_nothing
      end
    end

    # The pixels before the first column are dropped, one in each dot (https://gbdev.io/pandocs/Rendering.html).
    context 'when the scroll has a fine part' do
      subject(:renderer) { described_class.new(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.stripes) }

      before do
        renderer.change_scroll_x(0, 3)
        renderer.start(0)
      end

      it 'cuts that many pixels of the first tile' do
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(14)).to eq(([0] * 5) + ([1] * 8) + [2])
      end

      it 'draws the pixel of the column 5 that many dots later', :aggregate_failures do
        expect { renderer.catch_up(102) }.not_to(change { picture.drawn_frame[5] })
        expect { renderer.catch_up(103) }.to change { picture.drawn_frame[5] }.from(0).to(1)
      end
    end

    # The write falls in each dot of a line, with each fine scroll.
    context 'when it draws many dots at once and SCX changes' do
      subject(:paths) { DrawingPaths.new(VideoMemoryImage.stripes, change: :change_scroll_x, value: 0b0101_0010) }

      it('draws the same as dot by dot') { expect(paths.differences).to be_empty }
    end

    context 'when it draws many dots at once and SCY changes' do
      subject(:paths) do
        tiles = VideoMemoryImage.tile(0x55, 0x33) + VideoMemoryImage.tile(0xF0, 0x3C)
        video_bytes = VideoMemoryImage.with(0x8000 => tiles, 0x9820 => [1] * 32)

        DrawingPaths.new(video_bytes, change: :change_scroll_y, value: 8)
      end

      it('draws the same as dot by dot') { expect(paths.differences).to be_empty }
    end

    context 'when it draws many dots at once and the palette changes' do
      subject(:paths) do
        DrawingPaths.new(VideoMemoryImage.stripes, change: :change_background_palette, value: 0b00_01_10_11)
      end

      it('draws the same as dot by dot') { expect(paths.differences).to be_empty }
    end

    context 'when it draws many dots at once and LCDC changes' do
      subject(:paths) do
        tiles = VideoMemoryImage.tile(0x55, 0x33) + VideoMemoryImage.tile(0xF0, 0x3C)
        video_bytes = VideoMemoryImage.with(0x8000 => tiles, 0x9010 => tiles, 0x9C00 => [1] * 32)

        DrawingPaths.new(video_bytes, change: :change_control, value: 0b1000_1000)
      end

      it('draws the same as dot by dot') { expect(paths.differences).to be_empty }
    end
  end

  describe '#stop' do
    subject(:renderer) { described_class.new(fetcher:, picture:) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
    let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.stripes) }

    before { renderer.start(0) }

    it 'draws nothing more' do
      renderer.stop

      expect { renderer.catch_up(70_224) }.not_to(change { picture.drawn_frame.sum })
    end
  end

  # Gambatte's `scx_during_m3` judges both parts, but allows the first one to count a dot later (plan 11):
  # https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests/scx_during_m3
  describe '#change_scroll_x' do
    context 'when only the tile changes' do
      subject(:renderer) { described_class.new(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.stripes) }

      before { renderer.start(0) }

      # The third tile, whose number is read at the dot 86 + 16.
      it 'counts for a tile that is read in the same dot, or later' do
        renderer.change_scroll_x(102, 8)
        renderer.catch_up(456)

        expect(picture.drawn_frame[8, 16]).to eq(([1] * 8) + ([3] * 8))
      end

      it 'does not count for the tile that was read 1 dot before' do
        renderer.change_scroll_x(103, 8)
        renderer.catch_up(456)

        expect(picture.drawn_frame[8, 24]).to eq(([1] * 8) + ([2] * 8) + ([0] * 8))
      end
    end

    context 'when the fine part changes' do
      subject(:renderer) { described_class.new(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.stripes) }

      before do
        renderer.change_scroll_x(0, 5)
        renderer.start(0)
      end

      it 'counts while that many pixels were not dropped yet' do
        renderer.change_scroll_x(86, 3)
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(6)).to eq([0, 0, 0, 0, 0, 1])
      end

      it 'does not cut the line once the first pixel was drawn' do
        renderer.change_scroll_x(102, 0)
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(4)).to eq([0, 0, 0, 1])
      end

      # The PPU counts the dropped pixels, and compares the count with SCX. If it passed the new value already, it only
      # stops when it comes to it again, 8 dots later. SameBoy does this too
      # (https://github.com/LIJI32/SameBoy/blob/master/Core/display.c).
      it 'makes the line start 8 dots later when the count has passed it', :aggregate_failures do
        renderer.change_background_palette(0, 0b11_11_11_11)
        renderer.change_scroll_x(89, 1)

        expect { renderer.catch_up(94 + 8 + 1) }.not_to(change { picture.drawn_frame[0] })
        expect { renderer.catch_up(94 + 8 + 1 + 1) }.to change { picture.drawn_frame[0] }.from(0).to(3)
      end
    end
  end

  # Gambatte's `scy` judges it: https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests/scy
  describe '#change_scroll_y' do
    subject(:renderer) { described_class.new(fetcher:, picture:) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
    let(:fetcher) do
      tiles = VideoMemoryImage.tile(0xFF, 0x00) + VideoMemoryImage.tile(0x00, 0xFF)
      video_bytes = VideoMemoryImage.with(0x8010 => tiles, 0x9800 => [1] * 32, 0x9820 => [2] * 32)

      Ruby::Gbc::Ppu::BackgroundFetcher.new(video_bytes)
    end

    before { renderer.start(0) }

    it 'counts for a tile that is read in the same dot, or later' do
      renderer.change_scroll_y(102, 8)
      renderer.catch_up(456)

      expect(picture.drawn_frame[8, 16]).to eq(([1] * 8) + ([2] * 8))
    end

    it 'does not count for the tile that was read 1 dot before' do
      renderer.change_scroll_y(103, 8)
      renderer.catch_up(456)

      expect(picture.drawn_frame[16, 16]).to eq(([1] * 8) + ([2] * 8))
    end
  end

  # Mealybug's `m3_bgp_change` judges it (plan 11, decision 4):
  # https://github.com/mattcurrie/mealybug-tearoom-tests
  describe '#change_background_palette' do
    subject(:renderer) { described_class.new(fetcher:, picture:) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
    let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.with({})) }

    before do
      renderer.change_background_palette(0, 0b01)
      renderer.start(0)
    end

    it 'counts from its dot on, and in the dot before joins the old value and the new one' do
      renderer.change_background_palette(94 + 5, 0b10)
      renderer.catch_up(456)

      expect(picture.drawn_frame.first(8)).to eq([1, 1, 1, 1, 3, 2, 2, 2])
    end
  end

  # https://gbdev.io/pandocs/LCDC.html
  describe '#change_control' do
    context 'when the background goes off' do
      subject(:renderer) { described_class.new(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) do
        Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.with(0x8000 => VideoMemoryImage.tile(0xFF, 0xFF)))
      end

      before do
        renderer.change_background_palette(0, 0b11_10_00_01)
        renderer.start(0)
      end

      it 'draws the colour number 0 of the palette from that dot on' do
        renderer.change_control(94 + 5, 0b1001_0000)
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(8)).to eq([3, 3, 3, 3, 3, 1, 1, 1])
      end
    end

    # SameBoy joins the two values of this bit for a dot, as with the palette
    # (https://github.com/LIJI32/SameBoy/blob/master/Core/sm83_cpu.c, GB_CONFLICT_DMG_LCDC).
    context 'when the background goes on' do
      subject(:renderer) { described_class.new(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) do
        Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.with(0x8000 => VideoMemoryImage.tile(0xFF, 0xFF)))
      end

      before do
        renderer.change_control(0, 0b1001_0000)
        renderer.start(0)
      end

      it 'draws it from the dot before on' do
        renderer.change_control(94 + 5, 0b1001_0001)
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(8)).to eq([0, 0, 0, 0, 3, 3, 3, 3])
      end
    end

    context 'when the map changes' do
      subject(:renderer) { described_class.new(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) do
        solid_tile = VideoMemoryImage.tile(0xFF, 0x00)
        Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.with(0x8010 => solid_tile, 0x9C00 => [1] * 32))
      end

      before { renderer.start(0) }

      it 'counts for a tile that is read in the same dot, or later' do
        renderer.change_control(102, 0b1001_1001)
        renderer.catch_up(456)

        expect(picture.drawn_frame[8, 16]).to eq(([0] * 8) + ([1] * 8))
      end

      it 'does not count for the tile that was read 1 dot before' do
        renderer.change_control(103, 0b1001_1001)
        renderer.catch_up(456)

        expect(picture.drawn_frame[16, 16]).to eq(([0] * 8) + ([1] * 8))
      end
    end
  end
end

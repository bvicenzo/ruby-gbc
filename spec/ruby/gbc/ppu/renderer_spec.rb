# frozen_string_literal: true

# The dots are those of plans 10 and 14: the line starts at dot 0, mode 3 at 84, the fetcher at 85, and the first pixel
# comes out at 93. A write that the CPU ends in some dot counts from the one before on.
# The shades here are the numbers 0 to 3, and the screen has stripes of 8 pixels: white, light, dark, black, and again.
RSpec.describe Ruby::Gbc::Ppu::Renderer do
  # https://gbdev.io/pandocs/pixel_fifo.html#fifo-pixel-fetcher
  describe '#catch_up' do
    context 'when no frame started' do
      subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.stripes) }

      it('draws nothing') { expect { renderer.catch_up(70_224) }.not_to(change { picture.drawn_frame.sum }) }
    end

    context 'when a frame started' do
      subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.stripes) }

      before { renderer.start(1000) }

      it 'draws the pixel of the column 8 at the dot 101 of the line, and not before', :aggregate_failures do
        expect { renderer.catch_up(1000 + 101) }.not_to(change { picture.drawn_frame[8] })
        expect { renderer.catch_up(1000 + 102) }.to change { picture.drawn_frame[8] }.from(0).to(1)
      end

      it 'draws the whole line, tile after tile' do
        renderer.catch_up(1000 + 254)

        expect(picture.drawn_frame.first(160)).to eq((([0] * 8) + ([1] * 8) + ([2] * 8) + ([3] * 8)) * 5)
      end

      it 'does not start the next line before its time', :aggregate_failures do
        expect { renderer.catch_up(1000 + 456 + 101) }.not_to(change { picture.drawn_frame[160 + 8] })
        expect { renderer.catch_up(1000 + 456 + 102) }.to change { picture.drawn_frame[160 + 8] }.from(0).to(1)
      end

      it 'draws the 144 lines' do
        renderer.catch_up(1000 + (144 * 456))

        expect(picture.drawn_frame.each_slice(160).map(&:sum)).to eq([240] * 144)
      end

      # The first line of the next frame, 70 224 dots after that of this one.
      it 'goes on with the next frame, after VBlank' do
        renderer.catch_up(1000 + (144 * 456))
        picture.complete

        expect { renderer.catch_up(1000 + 70_224 + 102) }.to change { picture.drawn_frame.sum }.from(0).to(1)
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
      subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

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
        expect { renderer.catch_up(101) }.not_to(change { picture.drawn_frame[5] })
        expect { renderer.catch_up(102) }.to change { picture.drawn_frame[5] }.from(0).to(1)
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

    # https://gbdev.io/pandocs/Window.html. The background is black, and the window has stripes of 8 pixels, light and
    # dark. LCDC has 1111_0001: the window is on, and its map is the second.
    context 'when the window starts in the middle of a line' do
      subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.black_under_stripes) }

      before do
        renderer.change_control(0, 0b1111_0001)
        renderer.change_window_x(0, 7 + 20)
        renderer.change_window_y(0, 2)
        renderer.start(0)
      end

      it 'has only the background in the lines above it' do
        renderer.catch_up(2 * 456)

        expect(picture.drawn_frame.first(2 * 160)).to all(eq(3))
      end

      it 'has the background before its column, and the window from there on' do
        renderer.catch_up(3 * 456)

        window_pixels = (([1] * 8) + ([2] * 8)) * 9

        expect(picture.drawn_frame[2 * 160, 160]).to eq(([3] * 20) + window_pixels.first(140))
      end

      # https://gbdev.io/pandocs/Rendering.html#mode-3-length. Without the window, the pixel of the column 20 comes out at
      # the dot 113.
      it 'draws the pixel of its first column 6 dots later', :aggregate_failures do
        expect { renderer.catch_up((2 * 456) + 119) }.not_to(change { picture.drawn_frame[(2 * 160) + 20] })
        expect { renderer.catch_up((2 * 456) + 120) }.to change { picture.drawn_frame[(2 * 160) + 20] }.from(0).to(1)
      end

      it 'creates no object' do
        dot = 0

        expect { renderer.catch_up(dot += 70_224) }.to allocate_nothing
      end
    end

    context 'when the background is off in LCDC and the window on' do
      subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.black_under_stripes) }

      before do
        renderer.change_control(0, 0b1111_0000)
        renderer.change_window_x(0, 7 + 20)
        renderer.start(0)
      end

      it 'has none of them' do
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(160)).to all(eq(0))
      end
    end

    context 'when WX is 0' do
      subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.black_under_stripes) }

      before do
        renderer.change_control(0, 0b1111_0001)
        renderer.change_window_x(0, 0)
        renderer.start(0)
      end

      it 'has the window from the first column, with 7 pixels cut' do
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(17)).to eq([1] + ([2] * 8) + ([1] * 8))
      end

      # Mealybug's `m3_window_timing_wx_0` judges it (plan 12, decision 6).
      it 'cuts the fine part of the scroll too, and one pixel more' do
        renderer.change_scroll_x(0, 3)
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(14)).to eq(([2] * 5) + ([1] * 8) + [2])
      end

      # The same ROM judges this one. The first pixel comes out at the dot 93 with no window, 6 later with it, and 3 more
      # for the scroll.
      it 'takes 1 dot more than the window and the scroll take', :aggregate_failures do
        renderer.change_scroll_x(0, 3)

        expect { renderer.catch_up(93 + 6 + 3 + 1) }.not_to(change { picture.drawn_frame.first })
        expect { renderer.catch_up(93 + 6 + 3 + 2) }.to(change { picture.drawn_frame.first })
      end

      it 'does not start again in a line where the window went off and on' do
        renderer.change_control(140, 0b1101_0001)
        renderer.change_control(160, 0b1111_0001)
        renderer.catch_up(456)

        expect(picture.drawn_frame[80, 80]).to all(eq(3))
      end
    end

    # Plan 12, decision 2.
    context 'when WX is 166' do
      subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.black_under_stripes) }

      before do
        renderer.change_control(0, 0b1111_0001)
        renderer.change_window_x(0, 166)
        renderer.start(0)
      end

      it 'has the window only from the next line on, and there from its second tile', :aggregate_failures do
        renderer.catch_up(2 * 456)

        expect(picture.drawn_frame.first(160)).to all(eq(3))
        expect(picture.drawn_frame[160, 160]).to eq((([2] * 8) + ([1] * 8)) * 10)
      end
    end

    # Each row of the window's tile has a colour of its own. Plan 12, decision 2: the first line uses the first row,
    # though it does not have the window.
    context 'when WX is 166 in many lines' do
      subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) do
        rows = [[0xFF, 0x00], [0x00, 0xFF], [0xFF, 0xFF]].flatten
        Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.with(0x8010 => rows, 0x9C00 => [1] * 32))
      end

      before do
        renderer.change_control(0, 0b1111_0001)
        renderer.change_window_x(0, 166)
        renderer.start(0)
      end

      it 'has one more row of the window in each line, from the second on' do
        renderer.catch_up(3 * 456)

        expect(picture.drawn_frame.each_slice(160).first(3).map(&:first)).to eq([0, 2, 3])
      end
    end

    # Each row of the window's tile has a colour of its own.
    context 'when the window is off in some lines' do
      subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) do
        rows = [[0xFF, 0x00], [0x00, 0xFF], [0xFF, 0xFF]].flatten
        Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.with(0x8010 => rows, 0x9C00 => [1] * 32))
      end

      before do
        renderer.change_control(0, 0b1111_0001)
        renderer.change_window_x(0, 7)
        renderer.start(0)
      end

      it 'goes on with the next row when it is on again' do
        renderer.change_control(300, 0b1101_0001)
        renderer.change_control((3 * 456) + 300, 0b1111_0001)
        renderer.catch_up(6 * 456)

        expect(picture.drawn_frame.each_slice(160).first(6).map(&:first)).to eq([1, 0, 0, 0, 2, 3])
      end

      # https://gbdev.io/pandocs/Window.html: it can happen more than once in a line.
      it 'starts again in the same line, with the next row, at a new WX' do
        renderer.change_control(120, 0b1101_0001)
        renderer.change_window_x(124, 7 + 80)
        renderer.change_control(128, 0b1111_0001)
        renderer.catch_up(456)

        expect(picture.drawn_frame.values_at(0, 79, 80, 159)).to eq([1, 0, 2, 2])
      end
    end

    context 'when it draws many dots at once and there is a window' do
      subject(:paths) do
        DrawingPaths
          .new(VideoMemoryImage.black_under_stripes, registers: { change_control: 0b1111_0001 })
      end

      it('draws the same as dot by dot, with every WX') { expect(paths.differences_by_window_column).to be_empty }
    end

    context 'when it draws many dots at once and WX changes' do
      subject(:paths) do
        DrawingPaths.new(
          VideoMemoryImage.black_under_stripes,
          change: :change_window_x,
          value: 7 + 83,
          registers: { change_control: 0b1111_0001, change_window_x: 7 + 42 }
        )
      end

      it('draws the same as dot by dot') { expect(paths.differences).to be_empty }
    end

    # While the object is read, a pixel of the window still has to come out as a gap, and the new WX does not say so.
    context 'when it draws many dots at once and WX changes under an object' do
      subject(:paths) do
        DrawingPaths.new(
          VideoMemoryImage.black_under_stripes,
          object_bytes: ObjectMemoryImage.with([18, 1, 1, 0]),
          change: :change_window_x,
          value: 158,
          registers: { change_control: 0b1111_0011, change_window_x: 0 }
        )
      end

      it('draws the same as dot by dot') { expect(paths.differences).to be_empty }
    end

    context 'when it draws many dots at once and WY changes' do
      subject(:paths) do
        DrawingPaths.new(
          VideoMemoryImage.black_under_stripes,
          change: :change_window_y,
          value: 2,
          registers: { change_control: 0b1111_0001, change_window_x: 7 + 42, change_window_y: 100 }
        )
      end

      it('draws the same as dot by dot') { expect(paths.differences).to be_empty }
    end

    context 'when it draws many dots at once and the window goes off' do
      subject(:paths) do
        DrawingPaths.new(
          VideoMemoryImage.black_under_stripes,
          change: :change_control,
          value: 0b1101_0001,
          registers: { change_control: 0b1111_0001, change_window_x: 7 + 42 }
        )
      end

      it('draws the same as dot by dot') { expect(paths.differences).to be_empty }
    end

    context 'when it draws many dots at once and the window goes on' do
      subject(:paths) do
        DrawingPaths.new(
          VideoMemoryImage.black_under_stripes,
          change: :change_control,
          value: 0b1111_0001,
          registers: { change_control: 0b1101_0001, change_window_x: 7 + 42, change_window_y: 2 }
        )
      end

      it('draws the same as dot by dot') { expect(paths.differences).to be_empty }
    end

    context 'when it draws many dots at once and many registers change in each line' do
      subject(:pictures) { RandomPictures.new(1..1500) }

      it('draws the same as dot by dot') { expect(pictures.differences).to be_empty }
    end

    # A window that waits since the last line of the frame before covers the line 0, which has not reached WY. Mealybug's
    # `m3_wx_4_change` shows the pixel that enters where WX comes again.
    context 'when it draws many dots at once and WX comes again in a window that waited' do
      subject(:pictures) do
        [:itself, DotByDot.method(:make)].map do |way|
          picture = Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3])
          renderer = RendererBuilder.with_no_objects(fetcher:, picture:).then(&way)
          renderer.change_control(0, 0b1111_0001)
          renderer.change_window_x(0, 166)
          renderer.change_window_y(0, 143)
          renderer.start(0)
          renderer.catch_up(70_224 + 50)
          renderer.change_window_x(70_224 + 50, 7 + 40)
          renderer.catch_up(70_224 + 456)
          picture.drawn_frame.first(160)
        end
      end

      let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.black_under_stripes) }

      it 'has that pixel both ways', :aggregate_failures do
        expect(pictures.first).to eq(pictures.last)
        expect(pictures.last[39, 3]).to eq([2, 0, 1])
      end
    end

    # The window starts in the column 33, and its first tile goes out whole, because WX is far by then.
    context 'when it draws many dots at once and WX comes again after the first tile of the window' do
      subject(:pictures) do
        [:itself, DotByDot.method(:make)].map do |way|
          picture = Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3])
          renderer = RendererBuilder.with_no_objects(fetcher:, picture:).then(&way)
          renderer.change_control(0, 0b1111_0001)
          renderer.change_window_x(0, 40)
          renderer.start(0)
          renderer.change_window_x(128, 160)
          renderer.change_window_x(140, 48)
          renderer.catch_up(456)
          picture.drawn_frame.first(160)
        end
      end

      let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.black_under_stripes) }

      it 'has a pixel of the colour number 0 there both ways', :aggregate_failures do
        expect(pictures.first).to eq(pictures.last)
        expect(pictures.last[40, 3]).to eq([1, 0, 2])
      end
    end

    # The CPU cannot write twice to LCDC in 4 dots. But a leap promises the same as the dots, whatever happens. The first
    # tile of the window is being read when the window goes off, and when it comes back it starts again.
    context 'when it draws many dots at once and the window goes off and on while its first tile is read' do
      subject(:renderers) do
        [:itself, DotByDot.method(:make)].map do |way|
          picture = Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3])
          fetcher = Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.black_under_stripes)
          renderer = RendererBuilder.with_no_objects(fetcher:, picture:).then(&way)
          renderer.change_control(0, 0b1111_0001)
          renderer.change_window_x(0, 7 + 40)
          renderer.start(0)
          renderer.change_control(135, 0b1101_0001)
          renderer.change_control(139, 0b1111_0001)
          renderer
        end
      end

      it 'ends the line in the same dot both ways' do
        expect(renderers.map { |renderer| [renderer.line_drawn?(0, 263), renderer.line_drawn?(0, 264)] })
          .to all(eq([false, true]))
      end
    end

    # https://gbdev.io/pandocs/OAM.html. The background has stripes of 8 pixels, 0 to 3 in turns, and the tile 4 has the
    # colour number 1 in its left half. LCDC has 1001_0011: the objects are on.
    context 'when a line has an object' do
      subject(:renderer) { RendererBuilder.with_objects(video_bytes:, object_bytes:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:video_bytes) { VideoMemoryImage.stripes_and([0xF0, 0x00] * 8) }
      let(:object_bytes) { ObjectMemoryImage.with([16 + 2, 8 + 21, 4, 0]) }

      before do
        renderer.change_control(0, 0b1001_0011)
        renderer.change_object_palette(0, 0, 0b11_10_01_00)
        renderer.change_object_palette(0, 1, 0b00_01_10_11)
        renderer.start(0)
      end

      it 'has it over the background, which shows through its transparent pixels' do
        renderer.catch_up(3 * 456)

        expect(picture.drawn_frame[(2 * 160) + 16, 16]).to eq([2, 2, 2, 2, 2, 1, 1, 1, 1, 3, 3, 3, 3, 3, 3, 3])
      end

      it 'does not have it in the lines out of its rows' do
        renderer.catch_up(11 * 456)

        columns = picture.drawn_frame.each_slice(160).first(11).map { |line| line[21] }
        expect(columns).to eq([2, 2, 1, 1, 1, 1, 1, 1, 1, 1, 2])
      end

      it 'creates no object of Ruby' do
        dot = 0

        expect { renderer.catch_up(dot += 70_224) }.to allocate_nothing
      end
    end

    # The columns 16 to 31 of the background have the colour numbers 2 and 3, and the 32 to 39 have the 0.
    context 'when the background goes over an object' do
      subject(:renderer) { RendererBuilder.with_objects(video_bytes:, object_bytes:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:video_bytes) { VideoMemoryImage.stripes_and([0xFF, 0x00] * 8) }
      let(:object_bytes) { ObjectMemoryImage.with([16, 8 + 28, 4, 0b1000_0000]) }

      before do
        renderer.change_control(0, 0b1001_0011)
        renderer.change_object_palette(0, 0, 0b11_10_01_00)
        renderer.change_object_palette(0, 1, 0b00_01_10_11)
        renderer.start(0)
      end

      it 'has the object only where the background has the colour number 0' do
        renderer.catch_up(456)

        expect(picture.drawn_frame[28, 8]).to eq([3, 3, 3, 3, 1, 1, 1, 1])
      end

      # https://gbdev.io/pandocs/LCDC.html#lcdc0--bg-and-window-enablepriority
      it 'has all of the object when the background is off' do
        renderer.change_control(0, 0b1001_0010)
        renderer.catch_up(456)

        expect(picture.drawn_frame[28, 8]).to all(eq(1))
      end
    end

    # https://gbdev.io/pandocs/Palettes.html#ff48ff49--obp0-obp1-non-cgb-mode-only-obj-palette-0-1-data
    context 'when two objects use different palettes' do
      subject(:renderer) { RendererBuilder.with_objects(video_bytes:, object_bytes:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:video_bytes) { VideoMemoryImage.stripes_and([0xFF, 0x00] * 8) }
      let(:object_bytes) { ObjectMemoryImage.with([16, 8, 4, 0], [16, 16, 4, 0b0001_0000]) }

      before do
        renderer.change_control(0, 0b1001_0011)
        renderer.change_object_palette(0, 0, 0b11_10_01_00)
        renderer.change_object_palette(0, 1, 0b00_01_10_11)
        renderer.start(0)
      end

      it 'has the shades of each' do
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(16)).to eq(([1] * 8) + ([2] * 8))
      end
    end

    context 'when it draws many dots at once and there are objects' do
      subject(:paths) do
        object_bytes = ObjectMemoryImage.with([16, 0, 1, 0], [16, 5, 3, 0], [16 + 2, 80, 2, 0b1000_0000])

        DrawingPaths.new(
          VideoMemoryImage.with(0x8010 => [0x5A, 0x3C] * 24, 0x9800 => [0, 1] * 512),
          object_bytes:,
          registers: { change_control: 0b1001_0011 }
        )
      end

      it('draws the same as dot by dot, with every X') { expect(paths.differences_by_object_column).to be_empty }
    end

    context 'when it draws many dots at once and the palette of the objects changes' do
      subject(:paths) do
        DrawingPaths.new(
          VideoMemoryImage.with(0x8010 => [0x5A, 0x3C] * 8),
          object_bytes: ObjectMemoryImage.with([16 + 2, 50, 1, 0], [16 + 2, 90, 1, 0]),
          change: :change_object_palette,
          value: 0b01_10_11_00,
          registers: { change_control: 0b1001_0011 }
        )
      end

      it('draws the same as dot by dot') { expect(paths.differences).to be_empty }
    end

    context 'when it draws many dots at once and the objects go off' do
      subject(:paths) do
        DrawingPaths.new(
          VideoMemoryImage.with(0x8010 => [0x5A, 0x3C] * 8),
          object_bytes: ObjectMemoryImage.with([16 + 2, 50, 1, 0], [16 + 2, 90, 1, 0]),
          change: :change_control,
          value: 0b1001_0001,
          registers: { change_control: 0b1001_0011 }
        )
      end

      it('draws the same as dot by dot') { expect(paths.differences).to be_empty }
    end
  end

  # https://gbdev.io/pandocs/Rendering.html#mode-3-length. Mooneye's `intr_2_mode0_timing_sprites` measures the objects.
  describe '#line_drawn?' do
    context 'when nothing delays the line' do
      it('is true after 168 dots') { expect(LineLength.new.extra_dots).to eq(0) }
    end

    context 'when the scroll has a fine part' do
      it('takes that many dots more') { expect(LineLength.new(scroll_x: 8 + 5).extra_dots).to eq(5) }
    end

    context 'when the window is in the line' do
      it('takes 6 dots more') { expect(LineLength.new(window_x: 7 + 50).extra_dots).to eq(6) }
    end

    # The object waits for the tile under it, which takes up to 5 dots, and then 6.
    context 'when there is an object' do
      it 'takes 11 dots at the start of a tile, and less further on', :aggregate_failures do
        expect(LineLength.new(objects: [16]).extra_dots).to eq(11)
        expect(LineLength.new(objects: [16 + 3]).extra_dots).to eq(8)
        expect(LineLength.new(objects: [16 + 5]).extra_dots).to eq(6)
        expect(LineLength.new(objects: [16 + 7]).extra_dots).to eq(6)
      end

      it 'counts the tile by the scroll too' do
        expect(LineLength.new(objects: [16], scroll_x: 3).extra_dots).to eq(3 + 8)
      end

      it 'takes 11 dots with an X of 0, whatever the scroll', :aggregate_failures do
        expect(LineLength.new(objects: [0]).extra_dots).to eq(11)
        expect(LineLength.new(objects: [0], scroll_x: 3).extra_dots).to eq(3 + 11)
      end

      it('takes none past the end of the screen') { expect(LineLength.new(objects: [168]).extra_dots).to eq(0) }

      it 'takes none with the objects off' do
        expect(LineLength.new(objects: [16], control: 0b1011_0001).extra_dots).to eq(0)
      end
    end

    context 'when there are many objects' do
      it 'waits only once for each tile', :aggregate_failures do
        expect(LineLength.new(objects: [16, 16, 17]).extra_dots).to eq(11 + 6 + 6)
        expect(LineLength.new(objects: [16, 24]).extra_dots).to eq(11 + 11)
      end
    end

    context 'when it is asked about another line' do
      subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.stripes) }

      before { renderer.start(0) }

      it 'answers for the line that starts in that dot', :aggregate_failures do
        expect(renderer).to be_line_drawn(0, 300)
        expect(renderer).not_to be_line_drawn(456, 456 + 252)
        expect(renderer).to be_line_drawn(456, 456 + 253)
      end
    end
  end

  describe '#earliest_line_end' do
    subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
    let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.stripes) }

    before { renderer.start(0) }

    it 'is the end of a line with nothing in it, until something delays it', :aggregate_failures do
      expect(renderer.earliest_line_end(0)).to eq(253)
      renderer.change_scroll_x(60, 3)
      renderer.catch_up(200)
      expect(renderer.earliest_line_end(0)).to eq(253 + 3)
    end

    # A write can make the renderer finish a line before anybody asks when it ended.
    it 'is the end that the line had, once it is drawn' do
      renderer.change_scroll_x(60, 3)
      renderer.catch_up(400)

      expect(renderer.earliest_line_end(0)).to eq(253 + 3)
    end
  end

  # The first line after the LCD goes on. GBMicrotest's `int_hblank_nops_scx*` judge it:
  # https://github.com/aappleby/GBMicrotest
  describe '#start_with_lcd' do
    subject(:renderer) { RendererBuilder.with_objects(video_bytes:, object_bytes:, picture:) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
    let(:video_bytes) { VideoMemoryImage.stripes_and([0xFF, 0x00] * 8) }
    let(:object_bytes) { ObjectMemoryImage.with([16, 8, 4, 0]) }

    before { renderer.change_control(0, 0b1001_0011) }

    it 'draws the first line 2 dots later, and with no objects', :aggregate_failures do
      renderer.start_with_lcd(0)

      expect(renderer).not_to be_line_drawn(0, 254)
      expect(renderer).to be_line_drawn(0, 255)
      expect(picture.drawn_frame.first(8)).to all(eq(0))
    end

    it 'draws the others as always', :aggregate_failures do
      renderer.start_with_lcd(0)

      expect(renderer).not_to be_line_drawn(456, 456 + 252 + 11)
      expect(renderer).to be_line_drawn(456, 456 + 253 + 11)
      expect(picture.drawn_frame[160, 8]).to all(eq(1))
    end
  end

  # Each row of the window's tile has a colour of its own. The LCD goes off and on in the first line.
  describe '#start' do
    subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
    let(:fetcher) do
      rows = [[0xFF, 0x00], [0x00, 0xFF], [0xFF, 0xFF]].flatten
      Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.with(0x8010 => rows, 0x9C00 => [1] * 32))
    end

    before do
      renderer.change_control(0, 0b1111_0001)
      renderer.change_window_x(0, 7)
      renderer.start(0)
    end

    it 'draws the window from its first row again' do
      renderer.catch_up(300)
      renderer.start(1000)
      renderer.catch_up(1000 + 456)

      expect(picture.drawn_frame.first(160)).to all(eq(1))
    end
  end

  describe '#stop' do
    subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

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
      subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.stripes) }

      before { renderer.start(0) }

      # The third tile, whose number is read at the dot 86 + 16.
      it 'counts for a tile that is read in the same dot, or later' do
        renderer.change_scroll_x(103, 8)
        renderer.catch_up(456)

        expect(picture.drawn_frame[8, 16]).to eq(([1] * 8) + ([3] * 8))
      end

      it 'does not count for the tile that was read 1 dot before' do
        renderer.change_scroll_x(104, 8)
        renderer.catch_up(456)

        expect(picture.drawn_frame[8, 24]).to eq(([1] * 8) + ([2] * 8) + ([0] * 8))
      end
    end

    context 'when the fine part changes' do
      subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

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
        renderer.change_scroll_x(103, 0)
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(4)).to eq([0, 0, 0, 1])
      end

      # The PPU counts the dropped pixels, and compares the count with SCX. If it passed the new value already, it only
      # stops when it comes to it again, 8 dots later. SameBoy does this too
      # (https://github.com/LIJI32/SameBoy/blob/master/Core/display.c).
      it 'makes the line start 8 dots later when the count has passed it', :aggregate_failures do
        renderer.change_background_palette(0, 0b11_11_11_11)
        renderer.change_scroll_x(89, 1)

        expect { renderer.catch_up(93 + 8 + 1) }.not_to(change { picture.drawn_frame[0] })
        expect { renderer.catch_up(93 + 8 + 1 + 1) }.to change { picture.drawn_frame[0] }.from(0).to(3)
      end
    end
  end

  # Gambatte's `scy` judges it: https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests/scy
  describe '#change_scroll_y' do
    subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
    let(:fetcher) do
      tiles = VideoMemoryImage.tile(0xFF, 0x00) + VideoMemoryImage.tile(0x00, 0xFF)
      video_bytes = VideoMemoryImage.with(0x8010 => tiles, 0x9800 => [1] * 32, 0x9820 => [2] * 32)

      Ruby::Gbc::Ppu::BackgroundFetcher.new(video_bytes)
    end

    before { renderer.start(0) }

    it 'counts for a tile that is read in the same dot, or later' do
      renderer.change_scroll_y(103, 8)
      renderer.catch_up(456)

      expect(picture.drawn_frame[8, 16]).to eq(([1] * 8) + ([2] * 8))
    end

    it 'does not count for the tile that was read 1 dot before' do
      renderer.change_scroll_y(104, 8)
      renderer.catch_up(456)

      expect(picture.drawn_frame[16, 16]).to eq(([1] * 8) + ([2] * 8))
    end
  end

  # Mealybug's `m3_wx_6_change` judges it: https://github.com/mattcurrie/mealybug-tearoom-tests
  describe '#change_window_x' do
    subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
    let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.black_under_stripes) }

    before do
      renderer.change_control(0, 0b1111_0001)
      renderer.change_window_x(0, 166)
      renderer.start(0)
    end

    # The pixel of the column 20 comes out at the dot 114.
    it 'counts from the dot after it on' do
      renderer.change_window_x(113, 7 + 20)
      renderer.catch_up(456)

      expect(picture.drawn_frame[19, 3]).to eq([3, 1, 1])
    end

    it 'does not count for the pixel of its own dot' do
      renderer.change_window_x(114, 7 + 20)
      renderer.catch_up(456)

      expect(picture.drawn_frame.first(160)).to all(eq(3))
    end

    # Plan 14, "Three more rules of the window". Mealybug's `m3_wx_4_change` judges it. The window starts in the column
    # 10, and a tile of it in the 18, whose pixel comes out at the dot 117.
    it 'puts a pixel of the colour number 0 where WX comes again, if a tile starts there' do
      renderer.change_window_x(50, 7 + 10)
      renderer.change_window_x(114, 7 + 18)
      renderer.catch_up(456)

      expect(picture.drawn_frame[8, 20]).to eq([3, 3] + ([1] * 8) + [0] + ([2] * 8) + [1])
    end

    it 'puts none if no tile starts there' do
      renderer.change_window_x(50, 7 + 10)
      renderer.change_window_x(114, 7 + 19)
      renderer.catch_up(456)

      expect(picture.drawn_frame[8, 20]).to eq([3, 3] + ([1] * 8) + ([2] * 8) + ([1] * 2))
    end
  end

  # Mealybug's `m2_win_en_toggle` judges it: https://github.com/mattcurrie/mealybug-tearoom-tests
  describe '#change_window_y' do
    subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
    let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.black_under_stripes) }

    before do
      renderer.change_control(0, 0b1111_0001)
      renderer.change_window_x(0, 7)
      renderer.change_window_y(0, 100)
      renderer.start(0)
    end

    it 'shows the window from the next line on when it is the line that was just drawn', :aggregate_failures do
      renderer.change_window_y(300, 0)
      renderer.catch_up(2 * 456)

      expect(picture.drawn_frame.first(160)).to all(eq(3))
      expect(picture.drawn_frame[160, 9]).to eq(([1] * 8) + [2])
    end

    it 'shows it in the line that is about to be drawn' do
      renderer.change_window_y(456 + 40, 1)
      renderer.catch_up(2 * 456)

      expect(picture.drawn_frame[160, 9]).to eq(([1] * 8) + [2])
    end

    # Gambatte's `window/arg/late_wy_*` judge the dot in which a line is compared with WY:
    # https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests/window/arg
    it 'does not show it in a line that has another WY when it starts' do
      renderer.change_window_y(300, 1)
      renderer.change_window_y(456, 100)
      renderer.catch_up(2 * 456)

      expect(picture.drawn_frame[160, 9]).to all(eq(3))
    end

    it 'shows it in a line that has another WY only from the next dot on' do
      renderer.change_window_y(300, 1)
      renderer.change_window_y(456 + 1, 100)
      renderer.catch_up(2 * 456)

      expect(picture.drawn_frame[160, 9]).to eq(([1] * 8) + [2])
    end

    # The comparison comes a dot after the write, and the pixel of the column 20 at the dot 113. A window that is one
    # column late starts all the same (plan 14).
    it 'shows the window in this line if it is compared one dot after its column' do
      renderer.change_window_x(0, 7 + 20)
      renderer.change_window_y(113, 0)
      renderer.catch_up(456)

      expect(picture.drawn_frame[18, 4]).to eq([3, 3, 1, 1])
    end

    it 'does not show it if it is compared later' do
      renderer.change_window_x(0, 7 + 20)
      renderer.change_window_y(114, 0)
      renderer.catch_up(456)

      expect(picture.drawn_frame.first(160)).to all(eq(3))
    end

    # The PPU compares WY when the line starts, before this write.
    it 'keeps the window of a line that it no longer has' do
      renderer.change_window_y(300, 1)
      renderer.change_window_y(456 + 40, 100)
      renderer.catch_up(2 * 456)

      expect(picture.drawn_frame[160, 9]).to eq(([1] * 8) + [2])
    end

    it 'does not show it in a line that is over' do
      renderer.change_window_y(456 + 40, 0)
      renderer.catch_up(2 * 456)

      expect(picture.drawn_frame[160, 9]).to all(eq(3))
    end
  end

  # Mealybug's `m3_bgp_change` judges it (plan 11, decision 4):
  # https://github.com/mattcurrie/mealybug-tearoom-tests
  describe '#change_background_palette' do
    subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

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

  # The object is in the first 8 columns, and takes 11 dots, so the pixel of the column 0 comes out at the dot 104.
  describe '#change_object_palette' do
    subject(:renderer) { RendererBuilder.with_objects(video_bytes:, object_bytes:, picture:) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
    let(:video_bytes) { VideoMemoryImage.stripes_and([0xFF, 0x00] * 8) }
    let(:object_bytes) { ObjectMemoryImage.with([16, 8, 4, 0]) }

    before do
      renderer.change_control(0, 0b1001_0011)
      renderer.change_object_palette(0, 0, 0b00_00_01_00)
      renderer.start(0)
    end

    # As the palette of the background does.
    it 'counts from that dot on, and in the one before the two values are together' do
      renderer.change_object_palette(105 + 4, 0, 0b00_00_10_00)
      renderer.catch_up(456)

      expect(picture.drawn_frame.first(8)).to eq([1, 1, 1, 3, 2, 2, 2, 2])
    end

    it 'does not change the other palette' do
      renderer.change_object_palette(0, 1, 0b00_00_10_00)
      renderer.catch_up(456)

      expect(picture.drawn_frame.first(8)).to all(eq(1))
    end
  end

  # OAM is about to change: https://gbdev.io/pandocs/OAM.html#writing-data-to-oam.
  describe '#catch_up_with_search' do
    subject(:renderer) { RendererBuilder.with_objects(video_bytes:, object_bytes:, picture:) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
    let(:video_bytes) { VideoMemoryImage.stripes_and([0xFF, 0x00] * 8) }
    let(:object_bytes) { ObjectMemoryImage.with([16 + 1, 8, 4, 0]) }

    before do
      renderer.change_control(0, 0b1001_0011)
      renderer.change_object_palette(0, 0, 0b00_00_01_00)
      renderer.start(0)
    end

    it 'finds the objects of the next line that are looked at before that dot' do
      renderer.catch_up_with_search(456 + 3)
      object_bytes[0] = 0
      renderer.catch_up(2 * 456)

      expect(picture.drawn_frame[160, 8]).to all(eq(1))
    end

    it 'leaves the others for later' do
      renderer.catch_up_with_search(456 + 2)
      object_bytes[0] = 0
      renderer.catch_up(2 * 456)

      expect(picture.drawn_frame[160, 8]).to all(eq(0))
    end
  end

  # https://gbdev.io/pandocs/OAM_DMA_Transfer.html
  describe '#hide_objects' do
    subject(:renderer) { RendererBuilder.with_objects(video_bytes:, object_bytes:, picture:) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
    let(:video_bytes) { VideoMemoryImage.stripes_and([0xFF, 0x00] * 8) }
    let(:object_bytes) { ObjectMemoryImage.with([16, 8, 4, 0]) }

    before do
      renderer.change_control(0, 0b1001_0011)
      renderer.change_object_palette(0, 0, 0b00_00_01_00)
      renderer.start(0)
    end

    it 'takes them from the lines that are searched in that time, and not from the others' do
      renderer.hide_objects(300, 940)
      renderer.catch_up(5 * 456)

      expect(picture.drawn_frame.each_slice(160).first(5).map(&:first)).to eq([1, 0, 0, 1, 1])
    end

    it 'keeps those that the search found before' do
      renderer.hide_objects(20, 640)
      renderer.catch_up(456)

      expect(picture.drawn_frame.first(8)).to all(eq(1))
    end
  end

  # https://gbdev.io/pandocs/LCDC.html
  describe '#change_control' do
    context 'when the background goes off' do
      subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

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

    # SameBoy joins the two values of this bit for a dot, as with the palette, and Mealybug's `m3_lcdc_bg_en_change` shows
    # that they are not joined: https://github.com/mattcurrie/mealybug-tearoom-tests
    context 'when the background goes on' do
      subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) do
        Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.with(0x8000 => VideoMemoryImage.tile(0xFF, 0xFF)))
      end

      before do
        renderer.change_control(0, 0b1001_0000)
        renderer.start(0)
      end

      it 'draws it from that dot on' do
        renderer.change_control(94 + 5, 0b1001_0001)
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(8)).to eq([0, 0, 0, 0, 0, 3, 3, 3])
      end
    end

    context 'when the map changes' do
      subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) do
        solid_tile = VideoMemoryImage.tile(0xFF, 0x00)
        Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.with(0x8010 => solid_tile, 0x9C00 => [1] * 32))
      end

      before { renderer.start(0) }

      it 'counts for a tile that is read in the same dot, or later' do
        renderer.change_control(103, 0b1001_1001)
        renderer.catch_up(456)

        expect(picture.drawn_frame[8, 16]).to eq(([0] * 8) + ([1] * 8))
      end

      it 'does not count for the tile that was read 1 dot before' do
        renderer.change_control(104, 0b1001_1001)
        renderer.catch_up(456)

        expect(picture.drawn_frame[16, 16]).to eq(([0] * 8) + ([1] * 8))
      end
    end

    # Mealybug's `m3_lcdc_bg_en_change` and `m3_lcdc_obj_en_change` judge what follows. The first pixel comes out at the
    # dot 93.
    context 'when the background goes off just as the first pixel comes out' do
      subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) do
        Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.with(0x8000 => VideoMemoryImage.tile(0xFF, 0xFF)))
      end

      before { renderer.start(0) }

      it 'counts a dot sooner, and that pixel does not have it either' do
        renderer.change_control(93 + 2, 0b1001_0000)
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(3)).to eq([0, 0, 0])
      end

      it 'counts as always for the others' do
        renderer.change_control(93 + 3, 0b1001_0000)
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(3)).to eq([3, 3, 0])
      end
    end

    # The object is in the columns -4 to 3, and takes 7 dots, so the pixel of the column 0 comes out at the dot 100.
    context 'when the objects go off just as the first pixel comes out' do
      subject(:renderer) { RendererBuilder.with_objects(video_bytes:, object_bytes:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:video_bytes) { VideoMemoryImage.stripes_and([0xFF, 0x00] * 8) }
      let(:object_bytes) { ObjectMemoryImage.with([16, 4, 4, 0]) }

      before do
        renderer.change_control(0, 0b1001_0011)
        renderer.start(0)
      end

      it 'counts a dot sooner, and that pixel does not have them either' do
        renderer.change_control(100 + 2, 0b1001_0001)
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(3)).to eq([0, 0, 0])
      end

      it 'counts as always for the others' do
        renderer.change_control(100 + 3, 0b1001_0001)
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(3)).to eq([1, 1, 0])
      end
    end

    # The object starts in the column 8, whose pixel would come out at the dot 101. It is read from the 106 to the 111.
    context 'when the objects go off while one is read' do
      subject(:renderer) { RendererBuilder.with_objects(video_bytes:, object_bytes:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:video_bytes) { VideoMemoryImage.stripes_and([0xFF, 0xFF] * 8) }
      let(:object_bytes) { ObjectMemoryImage.with([16, 16, 4, 0]) }

      before do
        renderer.change_control(0, 0b1001_0011)
        renderer.start(0)
      end

      it 'gives it up a dot sooner, at the dot 108, and the pixels come out again', :aggregate_failures do
        renderer.change_control(110, 0b1001_0001)

        expect(renderer).not_to be_line_drawn(0, 253 + 6)
        expect(renderer).to be_line_drawn(0, 253 + 7)
        expect(picture.drawn_frame[8, 8]).to all(eq(1))
      end
    end

    # The object is in the first 8 columns, and takes 11 dots, so the pixel of the column 0 comes out at the dot 104.
    context 'when the objects go off' do
      subject(:renderer) { RendererBuilder.with_objects(video_bytes:, object_bytes:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:video_bytes) { VideoMemoryImage.stripes_and([0xFF, 0x00] * 8) }
      let(:object_bytes) { ObjectMemoryImage.with([16, 8, 4, 0]) }

      before do
        renderer.change_control(0, 0b1001_0011)
        renderer.change_object_palette(0, 0, 0b00_00_01_00)
        renderer.start(0)
      end

      it 'has none from that dot on' do
        renderer.change_control(105 + 5, 0b1001_0001)
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(8)).to eq([1, 1, 1, 1, 1, 0, 0, 0])
      end
    end

    # https://gbdev.io/pandocs/LCDC.html#lcdc2--obj-size. The tile 5, under the 4, has the colour number 1.
    context 'when the objects become tall' do
      subject(:renderer) { RendererBuilder.with_objects(video_bytes:, object_bytes:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:video_bytes) { VideoMemoryImage.stripes_and(([0] * 16) + ([0xFF, 0x00] * 8)) }
      let(:object_bytes) { ObjectMemoryImage.with([16, 8, 4, 0]) }

      before do
        renderer.change_control(0, 0b1001_0011)
        renderer.change_object_palette(0, 0, 0b00_00_01_00)
        renderer.start(0)
      end

      it 'has their second tile in the lines after it' do
        renderer.change_control((8 * 456) + 300, 0b1001_0111)
        renderer.catch_up(17 * 456)

        columns = picture.drawn_frame.each_slice(160).first(17).map(&:first)
        expect(columns).to eq(([0] * 9) + ([1] * 7) + [0])
      end

      it 'has it in a line whose search has not looked at them yet' do
        renderer.change_control((8 * 456) + 3, 0b1001_0111)
        renderer.catch_up(9 * 456)

        expect(picture.drawn_frame[8 * 160]).to eq(1)
      end

      it 'does not have it in a line whose search already looked at them' do
        renderer.change_control((8 * 456) + 4, 0b1001_0111)
        renderer.catch_up(9 * 456)

        expect(picture.drawn_frame[8 * 160]).to eq(0)
      end
    end

    # The line 1 is that of WY, and the window goes off after the line starts, with nobody having asked for its pixels.
    context 'when the window goes off in the line of WY, and on again in the next' do
      subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.black_under_stripes) }

      before do
        renderer.change_control(0, 0b1111_0001)
        renderer.change_window_x(0, 7)
        renderer.change_window_y(0, 1)
        renderer.start(0)
      end

      it 'has the window from the next line on', :aggregate_failures do
        renderer.change_control(456 + 40, 0b1101_0001)
        renderer.change_control((2 * 456) + 40, 0b1111_0001)
        renderer.catch_up(3 * 456)

        expect(picture.drawn_frame[160 + 1, 159]).to all(eq(3))
        expect(picture.drawn_frame[2 * 160, 9]).to eq(([1] * 8) + [2])
      end
    end

    # The window starts in the column 20, at the dot 113, and its first tile takes 6 dots.
    context 'when the window goes off while its first tile is read' do
      subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.black_under_stripes) }

      before do
        renderer.change_control(0, 0b1111_0001)
        renderer.change_window_x(0, 7 + 20)
        renderer.start(0)
      end

      it 'leaves no pixel of the colour number 0 in its place' do
        renderer.change_control(117, 0b1101_0001)
        renderer.catch_up(456)

        expect(picture.drawn_frame[18, 12]).to eq([3, 3] + ([1] * 8) + [3, 3])
      end
    end

    # Plan 14, "Three more rules of the window". Mealybug's `m3_lcdc_win_en_change_multiple_wx` judges it. The window would
    # start in the column 19, and is off then. The pixel of the 20 comes out at the dot 113.
    context 'when the window goes on one column after it would start' do
      subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.black_under_stripes) }

      before do
        renderer.change_control(0, 0b1111_0001)
        renderer.change_window_x(0, 7 + 19)
        renderer.start(0)
        renderer.change_control(40, 0b1101_0001)
      end

      it 'starts it then, and the screen goes one column behind and repeats the last pixel', :aggregate_failures do
        renderer.change_control(114, 0b1111_0001)
        renderer.catch_up(456)

        expect(picture.drawn_frame[17, 5]).to eq([3, 3, 1, 1, 1])
        expect(picture.drawn_frame[154, 6]).to eq([1, 2, 2, 2, 2, 2])
      end

      it 'does not start it two columns after' do
        renderer.change_control(115, 0b1111_0001)
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(160)).to all(eq(3))
      end

      it 'does not start it if WX was written in the dot before' do
        renderer.change_window_x(113, 7 + 19)
        renderer.change_control(114, 0b1111_0001)
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(160)).to all(eq(3))
      end
    end

    # With a WX of 6 the window would start before the column 0, whose pixel comes out at the dot 93.
    context 'when the window goes on just as the first pixel comes out, one column after it would start' do
      subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.black_under_stripes) }

      before do
        renderer.change_control(0, 0b1111_0001)
        renderer.change_window_x(0, 6)
        renderer.start(0)
        renderer.change_control(40, 0b1101_0001)
      end

      it 'starts it, and the screen has no column to go behind to' do
        renderer.change_control(94, 0b1111_0001)
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(10)).to eq(([1] * 8) + [2, 2])
      end
    end

    # The line is that of WY, and the PPU compares them when it starts, before this write.
    context 'when the window goes off before the first pixel, and on again in another line' do
      subject(:renderer) { RendererBuilder.with_no_objects(fetcher:, picture:) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:fetcher) { Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.black_under_stripes) }

      before do
        renderer.change_control(0, 0b1111_0001)
        renderer.change_window_x(0, 7)
        renderer.start(0)
      end

      # Where the window would start, the background has a pixel of the colour number 0 more: plan 14, "Three more rules
      # of the window".
      it 'has the window in the lines after it goes on, and a gap in its place in the others', :aggregate_failures do
        renderer.change_control(40, 0b1101_0001)
        renderer.change_control(456 + 300, 0b1111_0001)
        renderer.catch_up(3 * 456)

        expect(picture.drawn_frame.first(160)).to eq([0] + ([3] * 159))
        expect(picture.drawn_frame[160, 160]).to eq([0] + ([3] * 159))
        expect(picture.drawn_frame[2 * 160, 9]).to eq(([1] * 8) + [2])
      end
    end
  end
end

# frozen_string_literal: true

# When a write to each register counts on the Color (plans/26-cgb-palettes-and-attributes.md, decision 3). The dot of a
# write is the one in which the CPU ends it. The pixel of the column 0 comes out at the dot 93, and the number of the
# third tile is read at the dot 102. In Non-CGB mode the picture is in shades, 0 to 3, so most of these use it.
RSpec.describe Ruby::Gbc::Cgb::Renderer do
  describe '#catch_up' do
    context 'when it draws many dots at once in CGB mode' do
      subject(:pictures) { RandomPictures.new(1..1000, model: Ruby::Gbc::Cgb) }

      it('draws the same as dot by dot, whatever is written, and when') { expect(pictures.differences).to be_empty }
    end

    context 'when it draws many dots at once in Non-CGB mode' do
      subject(:pictures) { RandomPictures.new(1..500, model: Ruby::Gbc::Cgb::NonCgbMode) }

      it('draws the same as dot by dot, whatever is written, and when') { expect(pictures.differences).to be_empty }
    end

    # The tiles have attributes, and an object is near.
    context 'when it draws many dots at once and the choice of the tiles changes' do
      subject(:paths) do
        DrawingPaths.new(
          VideoMemoryImage.with_banks(
            { 0x8010 => [0x5A, 0x3C] * 8, 0x9010 => [0xF0, 0x81] * 8, 0x9800 => [0, 1] * 512 },
            { 0x9800 => [0b0010_0001, 0b0100_0010] * 512 }
          ),
          object_bytes: ObjectMemoryImage.with([16 + 2, 50, 1, 0]),
          change: :change_control,
          value: 0b1000_0011,
          registers: { change_control: 0b1001_0011 }
        )
      end

      it('draws the same as dot by dot') { expect(paths.differences).to be_empty }
    end
  end

  # Gambatte's `oamdma/late_sp00x_2` and `late_sp02x_2` judge it. The PPU looks at the object 1 at the dot 4 of the line,
  # and at the 2 at the dot 6.
  describe '#hide_objects' do
    subject(:renderer) do
      RendererBuilder.with_objects(
        video_bytes: VideoMemoryImage.with_banks({ 0x8000 => [0xFF, 0x00] * 8 }, {}),
        object_bytes: ObjectMemoryImage.with([0, 0, 0, 0], [16, 8, 0, 0], [16, 24, 0, 0]),
        picture:,
        model: Ruby::Gbc::Cgb::NonCgbMode
      )
    end

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }

    before do
      renderer.change_control(0, 0b1001_0010)
      renderer.change_object_palette(0, 0, 0b1100)
      renderer.start(0)
    end

    it 'still finds the objects of the first 2 dots' do
      renderer.hide_objects(2, 456)
      renderer.catch_up(456)

      expect(picture.drawn_frame.values_at(0, 16)).to eq([3, 0])
    end
  end

  describe '#hide_objects_in_pause' do
    subject(:renderer) do
      RendererBuilder.with_objects(
        video_bytes: VideoMemoryImage.with_banks({ 0x8000 => [0xFF, 0x00] * 8 }, {}),
        object_bytes: ObjectMemoryImage.with([0, 0, 0, 0], [16, 8, 0, 0], [16, 24, 0, 0]),
        picture:,
        model: Ruby::Gbc::Cgb::NonCgbMode
      )
    end

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }

    before do
      renderer.change_control(0, 0b1001_0010)
      renderer.change_object_palette(0, 0, 0b1100)
      renderer.start(0)
    end

    it 'still finds the objects of the first 2 dots' do
      renderer.hide_objects_in_pause(2, 456)
      renderer.catch_up(456)

      expect(picture.drawn_frame.values_at(0, 16)).to eq([3, 0])
    end
  end

  # Gambatte's `sprites` measure it.
  describe '#line_drawn?' do
    subject(:renderer) do
      RendererBuilder.with_objects(
        video_bytes: VideoMemoryImage.with_banks({}, {}),
        object_bytes: ObjectMemoryImage.with([16, 8, 4, 0]),
        picture: Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]),
        model: Ruby::Gbc::Cgb
      )
    end

    it 'has the time of the objects even when they are off', :aggregate_failures do
      renderer.change_control(0, 0b1001_0001)
      renderer.start(0)

      expect(renderer).not_to be_line_drawn(0, 252 + 11)
      expect(renderer).to be_line_drawn(0, 253 + 11)
    end
  end

  # Mealybug's `m3_scx_high_5_bits` and `m3_scx_low_3_bits` judge it, with Gambatte's `scx_during_m3`.
  describe '#change_scroll_x' do
    subject(:renderer) do
      RendererBuilder.with_objects(
        video_bytes: VideoMemoryImage.stripes + VideoMemoryImage.with({}),
        object_bytes: ObjectMemoryImage.with,
        picture:,
        model: Ruby::Gbc::Cgb::NonCgbMode
      )
    end

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }

    context 'when only the tile changes' do
      before { renderer.start(0) }

      it 'counts for a tile that is read 1 dot later' do
        renderer.change_scroll_x(101, 8)
        renderer.catch_up(456)

        expect(picture.drawn_frame[8, 16]).to eq(([1] * 8) + ([3] * 8))
      end

      it 'does not count for the tile that is read in the same dot' do
        renderer.change_scroll_x(102, 8)
        renderer.catch_up(456)

        expect(picture.drawn_frame[8, 24]).to eq(([1] * 8) + ([2] * 8) + ([0] * 8))
      end
    end

    # The PPU compares the count of the dropped pixels with SCX, and has 3 of them at the dot 88.
    context 'when the fine part changes' do
      before do
        renderer.change_scroll_x(0, 5)
        renderer.start(0)
      end

      it 'counts for the pixel of the same dot' do
        renderer.change_scroll_x(88, 3)
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(6)).to eq([0, 0, 0, 0, 0, 1])
      end

      it 'does not count for the one of the dot before', :aggregate_failures do
        renderer.change_scroll_x(89, 3)

        expect(renderer).not_to be_line_drawn(0, 252 + 3)
        expect(renderer).not_to be_line_drawn(0, 252 + 8 + 3)
        expect(renderer).to be_line_drawn(0, 253 + 8 + 3)
      end
    end

    # Gambatte's `scx_during_m3` and `m2int_m3stat` with `ds` in their names judge the double speed, here and below.
    context 'when only the tile changes at double speed' do
      before do
        renderer.speed_changed(double: true)
        renderer.start(0)
      end

      it 'counts for the tile that is read in the same dot' do
        renderer.change_scroll_x(102, 8)
        renderer.catch_up(456)

        expect(picture.drawn_frame[8, 16]).to eq(([1] * 8) + ([3] * 8))
      end
    end

    context 'when the fine part changes at double speed' do
      before do
        renderer.speed_changed(double: true)
        renderer.change_scroll_x(1, 5)
        renderer.start(0)
      end

      it 'counts for the pixel of the dot before' do
        renderer.change_scroll_x(89, 3)
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(6)).to eq([0, 0, 0, 0, 0, 1])
      end
    end
  end

  # Mealybug's `m3_scy_change` and Gambatte's `scy` judge it.
  describe '#change_scroll_y' do
    subject(:renderer) do
      tiles = VideoMemoryImage.tile(0xFF, 0x00) + VideoMemoryImage.tile(0x00, 0xFF)
      RendererBuilder.with_objects(
        video_bytes: VideoMemoryImage.with_banks({ 0x8010 => tiles, 0x9800 => [1] * 32, 0x9820 => [2] * 32 }, {}),
        object_bytes: ObjectMemoryImage.with,
        picture:,
        model: Ruby::Gbc::Cgb::NonCgbMode
      )
    end

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }

    before { renderer.start(0) }

    it 'counts for a tile that is read 1 dot later' do
      renderer.change_scroll_y(101, 8)
      renderer.catch_up(456)

      expect(picture.drawn_frame[8, 16]).to eq(([1] * 8) + ([2] * 8))
    end

    it 'does not count for the tile that is read in the same dot' do
      renderer.change_scroll_y(102, 8)
      renderer.catch_up(456)

      expect(picture.drawn_frame[16, 16]).to eq(([1] * 8) + ([2] * 8))
    end

    it 'counts for that one at double speed' do
      renderer.speed_changed(double: true)
      renderer.change_scroll_y(102, 8)
      renderer.catch_up(456)

      expect(picture.drawn_frame[8, 16]).to eq(([1] * 8) + ([2] * 8))
    end
  end

  # The background is black, and the window has stripes. The pixel of the column 20 comes out at the dot 113.
  describe '#change_window_x' do
    subject(:renderer) do
      RendererBuilder.with_objects(
        video_bytes: VideoMemoryImage.black_under_stripes + VideoMemoryImage.with({}),
        object_bytes: ObjectMemoryImage.with,
        picture:,
        model: Ruby::Gbc::Cgb::NonCgbMode
      )
    end

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }

    before do
      renderer.change_control(0, 0b1111_0001)
      renderer.change_window_x(0, 167)
      renderer.start(0)
    end

    it 'counts for the pixel of the same dot' do
      renderer.change_window_x(113, 7 + 20)
      renderer.catch_up(456)

      expect(picture.drawn_frame[19, 3]).to eq([3, 1, 1])
    end

    it 'does not count for the one of the dot before' do
      renderer.change_window_x(114, 7 + 20)
      renderer.catch_up(456)

      expect(picture.drawn_frame.first(160)).to all(eq(3))
    end

    it 'counts for the pixel of the same dot at double speed too' do
      renderer.speed_changed(double: true)
      renderer.change_window_x(113, 7 + 20)
      renderer.catch_up(456)

      expect(picture.drawn_frame[19, 3]).to eq([3, 1, 1])
    end
  end

  # Gambatte's `window/arg/late_wy_*` judge it.
  describe '#change_window_y' do
    subject(:renderer) do
      RendererBuilder.with_objects(
        video_bytes: VideoMemoryImage.black_under_stripes + VideoMemoryImage.with({}),
        object_bytes: ObjectMemoryImage.with,
        picture:,
        model: Ruby::Gbc::Cgb::NonCgbMode
      )
    end

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }

    before do
      renderer.change_control(0, 0b1111_0001)
      renderer.change_window_x(0, 7 + 20)
      renderer.change_window_y(0, 100)
      renderer.start(0)
    end

    it 'shows the window in this line if its column comes 5 dots later' do
      renderer.change_window_y(108, 0)
      renderer.catch_up(456)

      expect(picture.drawn_frame[19, 3]).to eq([3, 1, 1])
    end

    it 'does not show it if its column comes 4 dots later' do
      renderer.change_window_y(109, 0)
      renderer.catch_up(456)

      expect(picture.drawn_frame.first(160)).to all(eq(3))
    end

    it 'does not show it in a line that starts 4 dots later, and is not the new value' do
      renderer.change_window_y(300, 1)
      renderer.change_window_y(452, 100)
      renderer.catch_up(2 * 456)

      expect(picture.drawn_frame[160, 160]).to all(eq(3))
    end

    it 'shows it in a line that starts 3 dots later, because it was the old value' do
      renderer.change_window_y(300, 1)
      renderer.change_window_y(453, 100)
      renderer.catch_up(2 * 456)

      expect(picture.drawn_frame[160 + 19, 3]).to eq([3, 1, 1])
    end

    it 'shows the window at double speed if its column comes 2 dots later' do
      renderer.speed_changed(double: true)
      renderer.change_window_y(111, 0)
      renderer.catch_up(456)

      expect(picture.drawn_frame[19, 3]).to eq([3, 1, 1])
    end

    it 'does not show it at double speed if its column comes 1 dot later' do
      renderer.speed_changed(double: true)
      renderer.change_window_y(112, 0)
      renderer.catch_up(456)

      expect(picture.drawn_frame.first(160)).to all(eq(3))
    end
  end

  # Mealybug's `m3_bgp_change` judges it.
  describe '#change_background_palette' do
    subject(:renderer) do
      RendererBuilder.with_objects(
        video_bytes: VideoMemoryImage.with_banks({}, {}),
        object_bytes: ObjectMemoryImage.with,
        picture:,
        model: Ruby::Gbc::Cgb::NonCgbMode
      )
    end

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }

    before do
      renderer.change_background_palette(0, 0b01)
      renderer.start(0)
    end

    # On the DMG the one of the column 4 would have the bits of both.
    it 'counts from the pixel of the dot before, and the two values are never together' do
      renderer.change_background_palette(94 + 5, 0b10)
      renderer.catch_up(456)

      expect(picture.drawn_frame.first(8)).to eq([1, 1, 1, 1, 1, 2, 2, 2])
    end
  end

  # Mealybug's `m3_obp0_change` judges it. The object takes 11 dots, so the pixel of the column 0 comes out at the dot
  # 104.
  describe '#change_object_palette' do
    subject(:renderer) do
      RendererBuilder.with_objects(
        video_bytes: VideoMemoryImage.with_banks({ 0x8010 => [0xFF, 0x00] * 8 }, {}),
        object_bytes: ObjectMemoryImage.with([16, 8, 1, 0]),
        picture:,
        model: Ruby::Gbc::Cgb::NonCgbMode
      )
    end

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }

    before do
      renderer.change_control(0, 0b1001_0011)
      renderer.change_object_palette(0, 0, 0b0100)
      renderer.start(0)
    end

    it 'counts from the pixel of the dot before, and the two values are never together' do
      renderer.change_object_palette(105 + 5, 0, 0b1000)
      renderer.catch_up(456)

      expect(picture.drawn_frame.first(8)).to eq([1, 1, 1, 1, 1, 2, 2, 2])
    end
  end

  describe '#change_background_colour' do
    subject(:renderer) do
      RendererBuilder.with_objects(
        video_bytes: VideoMemoryImage.with_banks({}, {}),
        object_bytes: ObjectMemoryImage.with,
        picture:,
        model: Ruby::Gbc::Cgb
      )
    end

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }

    before do
      renderer.change_background_colour(0, 0, 0x1111)
      renderer.start(0)
    end

    it 'counts from the pixel of the same dot on' do
      renderer.change_background_colour(93 + 5, 0, 0x2222)
      renderer.catch_up(456)

      expect(picture.drawn_frame.first(8)).to eq(([0x1111] * 5) + ([0x2222] * 3))
    end
  end

  describe '#change_object_colour' do
    subject(:renderer) do
      RendererBuilder.with_objects(
        video_bytes: VideoMemoryImage.with_banks({ 0x8010 => [0xFF, 0x00] * 8 }, {}),
        object_bytes: ObjectMemoryImage.with([16, 8, 1, 0]),
        picture:,
        model: Ruby::Gbc::Cgb
      )
    end

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }

    before do
      renderer.change_control(0, 0b1001_0011)
      renderer.change_object_colour(0, 1, 0x1111)
      renderer.start(0)
    end

    it 'counts from the pixel of the same dot on' do
      renderer.change_object_colour(104 + 5, 1, 0x2222)
      renderer.catch_up(456)

      expect(picture.drawn_frame.first(8)).to eq(([0x1111] * 5) + ([0x2222] * 3))
    end
  end

  # The pause of a change of speed (https://gbdev.io/pandocs/CGB_Registers.html#ff4d--spd-cgb-mode-only-prepare-speed-switch).
  describe '#hide_colours' do
    subject(:renderer) do
      RendererBuilder.with_objects(
        video_bytes: VideoMemoryImage.with_banks({}, {}),
        object_bytes: ObjectMemoryImage.with,
        picture:,
        model: Ruby::Gbc::Cgb
      )
    end

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }

    before do
      renderer.change_background_colour(0, 0, 0x1111)
      renderer.start(0)
    end

    it 'makes the pixels black from that dot on, until they are shown again' do
      renderer.hide_colours(93 + 2)
      renderer.show_colours(93 + 5)
      renderer.catch_up(456)

      expect(picture.drawn_frame.first(8)).to eq(([0x1111] * 2) + ([0x0000] * 3) + ([0x1111] * 3))
    end
  end

  describe '#change_control' do
    # Mealybug's `m3_lcdc_bg_en_change` judges it.
    context 'when the background goes off in Non-CGB mode' do
      subject(:renderer) do
        RendererBuilder.with_objects(
          video_bytes: VideoMemoryImage.with_banks({ 0x8000 => [0xFF, 0xFF] * 8 }, {}),
          object_bytes: ObjectMemoryImage.with,
          picture:,
          model: Ruby::Gbc::Cgb::NonCgbMode
        )
      end

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }

      before { renderer.start(0) }

      it 'counts from the pixel of the same dot on' do
        renderer.change_control(93 + 5, 0b1001_0000)
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(8)).to eq([3, 3, 3, 3, 3, 0, 0, 0])
      end

      it 'counts from the pixel of the dot before on at double speed' do
        renderer.speed_changed(double: true)
        renderer.change_control(94 + 5, 0b1001_0000)
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(8)).to eq([3, 3, 3, 3, 3, 0, 0, 0])
      end
    end

    # Mealybug's `m3_lcdc_bg_map_change` judges it. The second map has the tile 1.
    context 'when the map changes' do
      subject(:renderer) do
        RendererBuilder.with_objects(
          video_bytes: VideoMemoryImage.with_banks({ 0x8010 => [0xFF, 0x00] * 8, 0x9C00 => [1] * 1024 }, {}),
          object_bytes: ObjectMemoryImage.with,
          picture:,
          model: Ruby::Gbc::Cgb::NonCgbMode
        )
      end

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }

      before { renderer.start(0) }

      it 'counts for a tile that is read 1 dot later' do
        renderer.change_control(101, 0b1001_1001)
        renderer.catch_up(456)

        expect(picture.drawn_frame[8, 16]).to eq(([0] * 8) + ([1] * 8))
      end

      it 'does not count for the tile that is read in the same dot' do
        renderer.change_control(102, 0b1001_1001)
        renderer.catch_up(456)

        expect(picture.drawn_frame[16, 16]).to eq(([0] * 8) + ([1] * 8))
      end

      it 'counts for that one at double speed' do
        renderer.speed_changed(double: true)
        renderer.change_control(102, 0b1001_1001)
        renderer.catch_up(456)

        expect(picture.drawn_frame[8, 16]).to eq(([0] * 8) + ([1] * 8))
      end
    end

    # The first byte of the third tile is read at the dot 104. The tile is the 1, which is black, and there is nothing
    # at $9010.
    context 'when the choice of the tiles changes in the dot after one of them is read' do
      subject(:renderer) do
        RendererBuilder.with_objects(
          video_bytes: VideoMemoryImage.with_banks({ 0x8010 => [0xFF, 0xFF] * 8, 0x9800 => [1] * 1024 }, {}),
          object_bytes: ObjectMemoryImage.with,
          picture:,
          model: Ruby::Gbc::Cgb::NonCgbMode
        )
      end

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }

      before { renderer.start(0) }

      it 'has the number of the tile in the place of that byte' do
        renderer.change_control(104, 0b1000_0001)
        renderer.catch_up(456)

        expect(picture.drawn_frame[8, 24]).to eq(([3] * 8) + ([0] * 7) + [1] + ([0] * 8))
      end
    end

    # Gambatte's `window/late_enable_*` judge it.
    context 'when the window goes on' do
      subject(:renderer) do
        RendererBuilder.with_objects(
          video_bytes: VideoMemoryImage.black_under_stripes + VideoMemoryImage.with({}),
          object_bytes: ObjectMemoryImage.with,
          picture:,
          model: Ruby::Gbc::Cgb::NonCgbMode
        )
      end

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }

      before do
        renderer.change_control(0, 0b1101_0001)
        renderer.change_window_x(0, 7 + 20)
        renderer.start(0)
      end

      it 'shows the window in this line if its column comes 5 dots later' do
        renderer.change_control(108, 0b1111_0001)
        renderer.catch_up(456)

        expect(picture.drawn_frame[19, 3]).to eq([3, 1, 1])
      end

      it 'does not show it if its column comes 4 dots later' do
        renderer.change_control(109, 0b1111_0001)
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(160)).to all(eq(3))
      end

      it 'shows it at double speed if its column comes 2 dots later' do
        renderer.speed_changed(double: true)
        renderer.change_control(111, 0b1111_0001)
        renderer.catch_up(456)

        expect(picture.drawn_frame[19, 3]).to eq([3, 1, 1])
      end
    end

    # Mealybug's `m3_lcdc_obj_size_change` judges it. The PPU looks at the object 10 at the dot 22, 2 after the one
    # before. It ends right above the first line, so only a tall one is in it.
    context 'when the size of the objects changes' do
      subject(:renderer) do
        RendererBuilder.with_objects(
          video_bytes: VideoMemoryImage.with_banks({ 0x8000 => [0xFF, 0x00] * 16 }, {}),
          object_bytes: ObjectMemoryImage.with(*([[0, 0, 0, 0]] * 10), [8, 8, 0, 0]),
          picture:,
          model: Ruby::Gbc::Cgb::NonCgbMode
        )
      end

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 0, 0, 3]) }

      before do
        renderer.change_control(0, 0b1001_0010)
        renderer.change_object_palette(0, 0, 0b1100)
        renderer.start(0)
      end

      it 'counts for an object that is looked at 1 dot later' do
        renderer.change_control(21, 0b1001_0110)
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(9)).to eq(([3] * 8) + [0])
      end

      it 'does not count for the one that is looked at in the same dot' do
        renderer.change_control(22, 0b1001_0110)
        renderer.catch_up(456)

        expect(picture.drawn_frame.first(9)).to all(eq(0))
      end
    end
  end
end

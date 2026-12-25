# frozen_string_literal: true

# The shades here are the numbers 0 to 3. Until a palette changes, each colour number has the shade of the same number.
# The object has only the colour number 1.
RSpec.describe Ruby::Gbc::Ppu::PixelMixer do
  describe '#put_pixel' do
    # LCDC has the background in the bit 0, and the objects in the bit 1.
    context 'when no object is there' do
      subject(:mixer) { described_class.new(picture:, object_line:, control: 0b11) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:object_line) { ObjectLineImage.with_one_object(column: 20) }

      it 'puts the shade that the palette of the background gives, in that line and column' do
        mixer.background_palette = 0b00_01_10_11

        expect { mixer.put_pixel(2, 19, 1) }.to change { picture.drawn_frame[(2 * 160) + 19] }.from(0).to(2)
      end

      # https://gbdev.io/pandocs/LCDC.html#lcdc0--bg-and-window-enablepriority
      it 'puts that of the colour number 0 when the background is off' do
        mixer.background_palette = 0b00_01_10_11
        mixer.control = 0b10

        expect { mixer.put_pixel(2, 19, 1) }.to change { picture.drawn_frame[(2 * 160) + 19] }.from(0).to(3)
      end
    end

    context 'when there is an object' do
      subject(:mixer) { described_class.new(picture:, object_line:, control: 0b11) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:object_line) { ObjectLineImage.with_one_object(column: 20) }

      it 'puts the shade that its palette gives, whatever the background has' do
        mixer.change_object_palette(0, 0b00_00_10_00)

        expect { mixer.put_pixel(0, 27, 3) }.to change { picture.drawn_frame[27] }.from(0).to(2)
      end

      # https://gbdev.io/pandocs/LCDC.html#lcdc1--obj-enable
      it 'puts that of the background when the objects are off' do
        mixer.control = 0b01

        expect { mixer.put_pixel(0, 27, 3) }.to change { picture.drawn_frame[27] }.from(0).to(3)
      end
    end

    # https://gbdev.io/pandocs/OAM.html#byte-3--attributesflags
    context 'when there is an object behind the background' do
      subject(:mixer) { described_class.new(picture:, object_line:, control: 0b11) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
      let(:object_line) { ObjectLineImage.with_one_object(column: 20, attributes: 0b1000_0000) }

      it 'puts the shade of the background' do
        expect { mixer.put_pixel(0, 20, 3) }.to change { picture.drawn_frame[20] }.from(0).to(3)
      end

      it 'puts that of the object where the background has the colour number 0' do
        expect { mixer.put_pixel(0, 20, 0) }.to change { picture.drawn_frame[20] }.from(0).to(1)
      end

      it 'puts that of the object when the background is off' do
        mixer.control = 0b10

        expect { mixer.put_pixel(0, 20, 3) }.to change { picture.drawn_frame[20] }.from(0).to(1)
      end
    end
  end

  # The object is in the columns 8 to 15.
  describe '#put_pixels' do
    subject(:mixer) { described_class.new(picture:, object_line:, control: 0b11) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
    let(:object_line) { ObjectLineImage.with_one_object(column: 8) }

    before { picture.drawn_frame.fill(9) }

    it 'puts as many pixels as it is told, the first in the highest bits' do
      mixer.put_pixels(1, 40, 0b00_01_10_11_11_10_01_00, 3)

      expect(picture.drawn_frame[160 + 39, 5]).to eq([9, 0, 1, 2, 9])
    end

    it 'puts the object where there is one' do
      mixer.put_pixels(1, 5, 0b00_01_10_11_11_10_01_00, 5)

      expect(picture.drawn_frame[160 + 5, 6]).to eq([0, 1, 2, 1, 1, 9])
    end

    it 'puts nothing before the first column of the screen' do
      mixer.put_pixels(1, -2, 0b00_01_10_11_11_10_01_00, 4)

      expect(picture.drawn_frame[160 - 2, 5]).to eq([9, 9, 2, 3, 9])
    end
  end

  describe '#put_tile' do
    subject(:mixer) { described_class.new(picture:, object_line: ObjectLineImage.with_no_object) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }

    before { picture.drawn_frame.fill(9) }

    it 'puts 8 pixels of the background, the first in the highest bits' do
      mixer.put_tile(1, 40, 0b00_01_10_11_11_10_01_00)

      expect(picture.drawn_frame[160 + 39, 10]).to eq([9, 0, 1, 2, 3, 3, 2, 1, 0, 9])
    end

    it 'puts the colour number 0 in all of them when the background is off' do
      mixer.control = 0b00
      mixer.put_tile(1, 40, 0b00_01_10_11_11_10_01_00)

      expect(picture.drawn_frame[160 + 40, 8]).to all(eq(0))
    end

    it 'has the shades of the palette of that moment', :aggregate_failures do
      mixer.background_palette = 0b00_01_10_11
      mixer.put_tile(1, 40, 0b00_01_10_11_11_10_01_00)
      expect(picture.drawn_frame[160 + 40, 8]).to eq([3, 2, 1, 0, 0, 1, 2, 3])

      mixer.join_background_palette(0b10_10_10_10)
      mixer.put_tile(1, 40, 0b00_01_10_11_11_10_01_00)
      expect(picture.drawn_frame[160 + 40, 8]).to eq([3, 2, 3, 2, 2, 3, 2, 3])
    end

    # The first time, it makes the 8 shades of these pixels.
    it 'creates no object for the pixels that it has already put' do
      mixer.put_tile(1, 40, 0b00_01_10_11_11_10_01_00)

      expect { mixer.put_tile(1, 48, 0b00_01_10_11_11_10_01_00) }.to allocate_nothing
    end
  end

  # In the dot before a new value counts, the screen has the bits of both (plan 11, decision 4).
  describe '#join_background_palette' do
    subject(:mixer) { described_class.new(picture:, object_line: ObjectLineImage.with_no_object) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }

    it 'has the bits of both until the new value comes', :aggregate_failures do
      mixer.join_background_palette(0b00_00_10_00)
      expect { mixer.put_pixel(0, 0, 1) }.to change { picture.drawn_frame[0] }.from(0).to(3)

      mixer.background_palette = 0b00_00_10_00
      expect { mixer.put_pixel(0, 0, 1) }.to change { picture.drawn_frame[0] }.to(2)
    end
  end

  describe '#join_object_palette' do
    subject(:mixer) { described_class.new(picture:, object_line:, control: 0b11) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
    let(:object_line) { ObjectLineImage.with_one_object(column: 0, attributes: 0b0001_0000) }

    it 'has the bits of both until the new value comes', :aggregate_failures do
      mixer.join_object_palette(1, 0b00_00_10_00)
      expect { mixer.put_pixel(0, 0, 0) }.to change { picture.drawn_frame[0] }.from(0).to(3)

      mixer.change_object_palette(1, 0b00_00_10_00)
      expect { mixer.put_pixel(0, 0, 0) }.to change { picture.drawn_frame[0] }.to(2)
    end

    it 'joins the next value with the last one, and not with an older', :aggregate_failures do
      mixer.change_object_palette(1, 0b00_00_00_00)
      mixer.join_object_palette(1, 0b00_00_10_00)

      expect { mixer.put_pixel(0, 0, 0) }.to change { picture.drawn_frame[0] }.from(0).to(2)
    end
  end

  # SameBoy (GB_CONFLICT_DMG_LCDC, https://github.com/LIJI32/SameBoy/blob/master/Core/sm83_cpu.c), and Mealybug's
  # `m3_lcdc_bg_en_change` and `m3_lcdc_obj_en_change`: in some moments a layer goes off before the rest of LCDC counts.
  describe '#turn_background_off' do
    subject(:mixer) { described_class.new(picture:, object_line:, control: 0b11) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
    let(:object_line) { ObjectLineImage.with_one_object(column: 8) }

    it 'leaves the objects on', :aggregate_failures do
      mixer.turn_background_off

      expect { mixer.put_pixel(0, 0, 3) }.not_to(change { picture.drawn_frame[0] })
      expect { mixer.put_pixel(0, 8, 3) }.to change { picture.drawn_frame[8] }.from(0).to(1)
    end
  end

  describe '#turn_objects_off' do
    subject(:mixer) { described_class.new(picture:, object_line:, control: 0b11) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
    let(:object_line) { ObjectLineImage.with_one_object(column: 8) }

    it 'leaves the background on' do
      mixer.turn_objects_off

      expect { mixer.put_pixel(0, 8, 3) }.to change { picture.drawn_frame[8] }.from(0).to(3)
    end
  end

  # The object is in the columns 8 to 15. Plan 14, "Three more rules of the window".
  describe '#fall_behind' do
    subject(:mixer) { described_class.new(picture:, object_line:, control: 0b11) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
    let(:object_line) { ObjectLineImage.with_one_object(column: 8) }

    it 'puts the pixels one column before theirs, until the line ends', :aggregate_failures do
      mixer.fall_behind

      expect { mixer.put_pixel(2, 8, 3) }.to change { picture.drawn_frame[(2 * 160) + 7] }.from(0).to(1)
      mixer.finish_line(2)
      expect { mixer.put_pixel(3, 8, 3) }.to change { picture.drawn_frame[(3 * 160) + 8] }.from(0).to(1)
    end
  end

  describe '#finish_line' do
    subject(:mixer) { described_class.new(picture:, object_line: ObjectLineImage.with_no_object) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }

    it 'repeats the last pixel in the columns that are missing' do
      mixer.fall_behind
      mixer.put_pixel(2, 159, 3)
      mixer.finish_line(2)

      expect(picture.drawn_frame[(2 * 160) + 157, 4]).to eq([0, 3, 3, 0])
    end

    it 'does it for as many columns as the screen is behind' do
      2.times { mixer.fall_behind }
      mixer.put_pixel(2, 159, 3)
      mixer.finish_line(2)

      expect(picture.drawn_frame[(2 * 160) + 156, 5]).to eq([0, 3, 3, 3, 0])
    end

    it 'changes nothing in a line that is whole' do
      mixer.put_pixel(2, 158, 3)

      expect { mixer.finish_line(2) }.not_to(change { picture.drawn_frame.sum })
    end
  end

  # A tile goes to the screen at once, so nothing may be in its way.
  describe '#free_tile?' do
    context 'when the line has no object' do
      subject(:mixer) { described_class.new(picture:, object_line: ObjectLineImage.with_no_object) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }

      it('is true') { expect(mixer).to be_free_tile(0) }
    end

    context 'when the screen is behind' do
      subject(:mixer) { described_class.new(picture:, object_line: ObjectLineImage.with_no_object) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }

      it 'is false until the line ends', :aggregate_failures do
        expect { mixer.fall_behind }.to change { mixer.free_tile?(0) }.from(true).to(false)
        expect { mixer.finish_line(0) }.to change { mixer.free_tile?(0) }.to(true)
      end
    end

    context 'when the line has an object' do
      subject(:mixer) { described_class.new(picture:, object_line: ObjectLineImage.with_one_object(column: 100)) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }

      it 'is false only near it', :aggregate_failures do
        expect(mixer).to be_free_tile(80)
        expect(mixer).not_to be_free_tile(100)
      end
    end
  end
end

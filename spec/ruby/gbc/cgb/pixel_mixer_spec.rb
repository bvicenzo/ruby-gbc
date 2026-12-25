# frozen_string_literal: true

# The picture in CGB mode: 8 palettes of 4 colours for the background, and 8 for the objects
# (https://gbdev.io/pandocs/Palettes.html#lcd-color-palettes-cgb-only). Here the colours of the background are the
# numbers 100 to 131, and those of the objects 200 to 231, so a pixel says which colour it is.
RSpec.describe Ruby::Gbc::Cgb::PixelMixer do
  describe '#put_pixel' do
    context 'when there is no object' do
      subject(:mixer) { ColourMixerBuilder.with(picture:, object_line: ColourObjectLineImage.with_no_object) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 0, 0, 0]) }

      it 'puts the colour of the palette that the attributes say' do
        mixer.tile_attributes = 0b0000_0101

        expect { mixer.put_pixel(1, 20, 3) }.to change { picture.drawn_frame[160 + 20] }.to(100 + (5 * 4) + 3)
      end

      # On the DMG the background would be of the colour number 0.
      it 'puts it with the bit 0 of LCDC off too' do
        mixer.control = 0b10

        expect { mixer.put_pixel(0, 20, 3) }.to change { picture.drawn_frame[20] }.to(103)
      end
    end

    context 'when the objects are off' do
      subject(:mixer) { ColourMixerBuilder.with(picture:, object_line:, control: 0b01) }

      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 0, 0, 0]) }
      let(:object_line) { ColourObjectLineImage.with_one_object(column: 20) }

      it 'puts the background' do
        expect { mixer.put_pixel(0, 20, 0) }.to change { picture.drawn_frame[20] }.to(100)
      end
    end

    # The rows of the table of https://gbdev.io/pandocs/Tile_Maps.html#bg-to-obj-priority-in-cgb-mode, which asks for
    # the bit 0 of LCDC, the bit 7 of the object, and the bit 7 of the background.
    context 'when there is an object, of the palette 6 and the colour number 1' do
      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 0, 0, 0]) }
      let(:object_colour) { 200 + (6 * 4) + 1 }

      context 'and the background is of the colour number 0' do
        subject(:mixer) { ColourMixerBuilder.with(picture:, object_line:, control: 0b11) }

        let(:object_line) { ColourObjectLineImage.with_one_object(column: 20, attributes: 0b1000_0110) }

        it 'puts the object, whatever the three bits' do
          mixer.tile_attributes = 0b1000_0000

          expect { mixer.put_pixel(0, 20, 0) }.to change { picture.drawn_frame[20] }.to(object_colour)
        end
      end

      context 'and the three are off' do
        subject(:mixer) { ColourMixerBuilder.with(picture:, object_line:, control: 0b10) }

        let(:object_line) { ColourObjectLineImage.with_one_object(column: 20, attributes: 0b0000_0110) }

        it 'puts the object' do
          expect { mixer.put_pixel(0, 20, 1) }.to change { picture.drawn_frame[20] }.to(object_colour)
        end
      end

      context 'and only that of the background is on' do
        subject(:mixer) { ColourMixerBuilder.with(picture:, object_line:, control: 0b10) }

        let(:object_line) { ColourObjectLineImage.with_one_object(column: 20, attributes: 0b0000_0110) }

        it 'puts the object' do
          mixer.tile_attributes = 0b1000_0000

          expect { mixer.put_pixel(0, 20, 1) }.to change { picture.drawn_frame[20] }.to(object_colour)
        end
      end

      context 'and only that of the object is on' do
        subject(:mixer) { ColourMixerBuilder.with(picture:, object_line:, control: 0b10) }

        let(:object_line) { ColourObjectLineImage.with_one_object(column: 20, attributes: 0b1000_0110) }

        it 'puts the object' do
          expect { mixer.put_pixel(0, 20, 1) }.to change { picture.drawn_frame[20] }.to(object_colour)
        end
      end

      context 'and the bit of LCDC is off, and the other two are on' do
        subject(:mixer) { ColourMixerBuilder.with(picture:, object_line:, control: 0b10) }

        let(:object_line) { ColourObjectLineImage.with_one_object(column: 20, attributes: 0b1000_0110) }

        it 'puts the object' do
          mixer.tile_attributes = 0b1000_0000

          expect { mixer.put_pixel(0, 20, 1) }.to change { picture.drawn_frame[20] }.to(object_colour)
        end
      end

      context 'and the bit of LCDC is on, and those of the object and of the background are off' do
        subject(:mixer) { ColourMixerBuilder.with(picture:, object_line:, control: 0b11) }

        let(:object_line) { ColourObjectLineImage.with_one_object(column: 20, attributes: 0b0000_0110) }

        it 'puts the object' do
          expect { mixer.put_pixel(0, 20, 1) }.to change { picture.drawn_frame[20] }.to(object_colour)
        end
      end

      context 'and the bit of LCDC is on, and only that of the background is on' do
        subject(:mixer) { ColourMixerBuilder.with(picture:, object_line:, control: 0b11) }

        let(:object_line) { ColourObjectLineImage.with_one_object(column: 20, attributes: 0b0000_0110) }

        it 'puts the background' do
          mixer.tile_attributes = 0b1000_0000

          expect { mixer.put_pixel(0, 20, 1) }.to change { picture.drawn_frame[20] }.to(101)
        end
      end

      context 'and the bit of LCDC is on, and only that of the object is on' do
        subject(:mixer) { ColourMixerBuilder.with(picture:, object_line:, control: 0b11) }

        let(:object_line) { ColourObjectLineImage.with_one_object(column: 20, attributes: 0b1000_0110) }

        it 'puts the background' do
          expect { mixer.put_pixel(0, 20, 1) }.to change { picture.drawn_frame[20] }.to(101)
        end
      end

      context 'and the three are on' do
        subject(:mixer) { ColourMixerBuilder.with(picture:, object_line:, control: 0b11) }

        let(:object_line) { ColourObjectLineImage.with_one_object(column: 20, attributes: 0b1000_0110) }

        it 'puts the background' do
          mixer.tile_attributes = 0b1000_0000

          expect { mixer.put_pixel(0, 20, 1) }.to change { picture.drawn_frame[20] }.to(101)
        end
      end
    end
  end

  describe '#put_tile' do
    subject(:mixer) { ColourMixerBuilder.with(picture:, object_line: ColourObjectLineImage.with_no_object) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 0, 0, 0]) }

    it 'puts 8 pixels of the palette of the tile, the first in the highest bits' do
      mixer.tile_attributes = 0b0000_0001
      mixer.put_tile(1, 40, 0b00_01_10_11_11_10_01_00)

      expect(picture.drawn_frame[160 + 39, 10]).to eq([0, 104, 105, 106, 107, 107, 106, 105, 104, 0])
    end

    it 'has the colours of that moment' do
      mixer.put_tile(1, 40, 0b00_01_10_11_11_10_01_00)
      mixer.change_background_colour(2, 5)
      mixer.put_tile(1, 40, 0b00_01_10_11_11_10_01_00)

      expect(picture.drawn_frame[160 + 40, 8]).to eq([100, 101, 5, 103, 103, 5, 101, 100])
    end

    # The first time, it makes the colours of these pixels.
    it 'creates no object for the pixels that it has already put' do
      mixer.put_tile(1, 40, 0b00_01_10_11_11_10_01_00)

      expect { mixer.put_tile(1, 48, 0b00_01_10_11_11_10_01_00) }.to allocate_nothing
    end
  end

  # BGP, OBP0 and OBP1 are of the DMG and of Non-CGB mode: https://gbdev.io/pandocs/Palettes.html.
  describe '#background_palette=' do
    subject(:mixer) { ColourMixerBuilder.with(picture:, object_line: ColourObjectLineImage.with_no_object) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 0, 0, 0]) }

    it 'changes no colour' do
      mixer.background_palette = 0

      expect { mixer.put_pixel(0, 20, 3) }.to change { picture.drawn_frame[20] }.to(103)
    end
  end

  describe '#change_object_palette' do
    subject(:mixer) { ColourMixerBuilder.with(picture:, object_line:, control: 0b11) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 0, 0, 0]) }
    let(:object_line) { ColourObjectLineImage.with_one_object(column: 20) }

    it 'changes no colour' do
      mixer.change_object_palette(0, 0)

      expect { mixer.put_pixel(0, 20, 0) }.to change { picture.drawn_frame[20] }.to(201)
    end
  end

  # In the pause of a change of speed the PPU does not reach the colours.
  describe '#hide_colours' do
    subject(:mixer) { ColourMixerBuilder.with(picture:, object_line:, control: 0b11) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [9, 9, 9, 9]) }
    let(:object_line) { ColourObjectLineImage.with_one_object(column: 20) }

    before { mixer.put_tile(0, 0, 0b01_01_01_01_01_01_01_01) }

    it 'makes every pixel black, of a tile, of the background and of an object' do
      mixer.hide_colours
      mixer.put_tile(0, 0, 0b01_01_01_01_01_01_01_01)
      mixer.put_pixel(0, 8, 2)
      mixer.put_pixel(0, 20, 0)

      expect([*picture.drawn_frame.first(9), picture.drawn_frame[20]]).to eq([0x0000] * 10)
    end
  end

  describe '#show_colours' do
    subject(:mixer) { ColourMixerBuilder.with(picture:, object_line:, control: 0b11) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [9, 9, 9, 9]) }
    let(:object_line) { ColourObjectLineImage.with_one_object(column: 20) }

    before do
      mixer.hide_colours
      mixer.put_tile(0, 0, 0b01_01_01_01_01_01_01_01)
    end

    it 'gives back the colours that there were', :aggregate_failures do
      mixer.show_colours
      mixer.put_tile(0, 0, 0b01_01_01_01_01_01_01_01)
      mixer.put_pixel(0, 20, 0)

      expect(picture.drawn_frame.first(8)).to eq([101] * 8)
      expect(picture.drawn_frame[20]).to be_between(200, 231)
    end
  end
end

# frozen_string_literal: true

require 'chunky_png'

RSpec.describe TestRoms::PictureColours do
  describe '.for' do
    # The first is light grey.
    context 'when the console is the DMG' do
      let(:colours) { described_class.for(Ruby::Gbc::Dmg, 'mealybug/line.gb') }

      it 'compares shades, which have names', :aggregate_failures do
        expect(colours.of_screen(Ruby::Gbc::Dmg::GREY_SHADES[1])).to eq(1)
        expect(colours.of_picture(ChunkyPNG::Color.grayscale(0xAA))).to eq(1)
        expect(colours.name_of(1)).to eq('light grey')
        expect(colours.pixel_of(1)).to eq(ChunkyPNG::Color.grayscale(0xAA))
      end

      it('knows no colour') { expect(colours.of_picture(ChunkyPNG::Color.rgb(0xFF, 0, 0))).to be_nil }
    end

    # Mealybug's `m3_bgp_change_cgb_c.png` has this green, and `m3_obp0_change_cgb_c.png` this pink. They are colours of
    # the palettes that the boot ROM gives to a game that it does not know.
    context 'when the console is the Color in Non-CGB mode' do
      let(:colours) { described_class.for(Ruby::Gbc::Cgb::NonCgbMode, 'mealybug/line.gb') }

      it 'compares colours, as with the other games', :aggregate_failures do
        expect(colours.of_screen(0x1BEF)).to eq(colours.of_picture(ChunkyPNG::Color.rgb(0x7B, 0xFF, 0x31)))
        expect(colours.of_screen(0x421F)).to eq(colours.of_picture(ChunkyPNG::Color.rgb(0xFF, 0x84, 0x84)))
      end
    end

    # The 5 bits of red are 1, those of green 2 and those of blue 16. The conversions are in docs/test-roms.md.
    context 'when the console is the Color in CGB mode' do
      let(:colours) { described_class.for(Ruby::Gbc::Cgb, 'cgb-acid2/cgb-acid2.gbc') }

      it 'compares colours, which have numbers', :aggregate_failures do
        expect(colours.of_screen(0b10000_00010_00001)).to eq(ChunkyPNG::Color.rgb(8, 16, 132))
        expect(colours.of_picture(ChunkyPNG::Color.rgb(8, 16, 132))).to eq(ChunkyPNG::Color.rgb(8, 16, 132))
        expect(colours.name_of(ChunkyPNG::Color.rgb(8, 16, 132))).to eq('#081084')
        expect(colours.pixel_of(ChunkyPNG::Color.rgb(8, 16, 132))).to eq(ChunkyPNG::Color.rgb(8, 16, 132))
      end
    end

    context 'when that ROM is one of Gambatte' do
      let(:colours) { described_class.for(Ruby::Gbc::Cgb, 'test_roms/gambatte/line.gbc') }

      it 'mixes the channels as its pictures do' do
        expect(colours.of_screen(0b10000_00010_00001)).to eq(ChunkyPNG::Color.rgb(16, 44, 91))
      end
    end
  end
end

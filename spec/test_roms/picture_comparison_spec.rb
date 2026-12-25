# frozen_string_literal: true

require 'chunky_png'
require 'tmpdir'

# The programs here end at once, and leave the screen white or black: a palette of $FF makes every pixel black.
RSpec.describe TestRoms::PictureComparison do
  describe '.of' do
    let(:directory) { Dir.mktmpdir }

    after { FileUtils.remove_entry(directory) }

    context 'when no picture goes with the ROM' do
      before { File.binwrite(File.join(directory, 'line.gb'), RomImage.build) }

      it 'says so' do
        expect { described_class.of(File.join(directory, 'line.gb')) }
          .to raise_error(TestRoms::PictureError, /line.gb has no picture for this console next to it/)
      end
    end

    context 'when a picture has the name of the ROM' do
      before do
        File.binwrite(File.join(directory, 'line.gb'), RomImage.with_program([[0x40], [0x18, 0xFD]], length: 2))
        ChunkyPNG::Image.new(160, 144, ChunkyPNG::Color::WHITE).save(File.join(directory, 'line.png'))
      end

      it 'compares the ROM with it' do
        expect(described_class.of(File.join(directory, 'line.gb')).difference).to be_nil
      end
    end

    # The suites name them in different ways. The one of the Color is all black here.
    context 'when there is a picture for each model' do
      let(:rom_path) { File.join(directory, 'line-a.gb') }

      before do
        File.binwrite(rom_path, RomImage.with_program([[0x40], [0x18, 0xFD]], length: 2))
        ChunkyPNG::Image.new(160, 144, ChunkyPNG::Color::WHITE).save(File.join(directory, 'line_a_dmg08.png'))
        ChunkyPNG::Image.new(160, 144, ChunkyPNG::Color::BLACK).save(File.join(directory, 'line_a_cgb04c.png'))
      end

      it('takes that of the DMG') { expect(described_class.of(rom_path).difference).to be_nil }

      it 'takes that of the Color for a Color' do
        expect(described_class.of(rom_path, model_name: 'cgb').difference)
          .to include('is #ffffff and should be #000000')
      end
    end

    # As Mealybug, which has pictures of two revisions of the Color.
    context 'when there are more pictures of the model' do
      let(:rom_path) { File.join(directory, 'line.gb') }

      before do
        File.binwrite(rom_path, RomImage.with_program([[0x40], [0x18, 0xFD]], length: 2))
        ChunkyPNG::Image.new(160, 144, ChunkyPNG::Color::WHITE).save(File.join(directory, 'line_cgb_c.png'))
        ChunkyPNG::Image.new(160, 144, ChunkyPNG::Color::BLACK).save(File.join(directory, 'line_cgb_d.png'))
      end

      it 'takes the one whose name ends as it is told' do
        expect(described_class.of(rom_path, model_name: 'cgb', endings: ['_cgb_d']).difference)
          .to include('is #ffffff and should be #000000')
      end
    end
  end

  describe '#difference' do
    let(:directory) { Dir.mktmpdir }
    let(:rom_path) { File.join(directory, 'line.gb') }
    let(:picture_path) { File.join(directory, 'line.png') }

    after { FileUtils.remove_entry(directory) }

    # LD B, B, and a jump back to it.
    context 'when the ROM ends with LD B, B' do
      subject(:comparison) { described_class.new(rom_path:, picture_path:) }

      before { File.binwrite(rom_path, RomImage.with_program([[0x40], [0x18, 0xFD]], length: 2)) }

      context 'and the pictures are equal' do
        before { ChunkyPNG::Image.new(160, 144, ChunkyPNG::Color::WHITE).save(picture_path) }

        it('is nothing') { expect(comparison.difference).to be_nil }
      end

      context 'and some pixels are not' do
        before do
          expected = ChunkyPNG::Image.new(160, 144, ChunkyPNG::Color::WHITE)
          expected[7, 3] = ChunkyPNG::Color.rgb(0x55, 0x55, 0x55)
          expected[9, 5] = ChunkyPNG::Color::BLACK
          expected.save(picture_path)
        end

        it 'says how many, and which is the first' do
          expect(comparison.difference)
            .to eq('pixels that differ: 2. The first, in column 7 of line 3, is white and should be dark grey')
        end
      end
    end

    context 'when the picture has a colour that is no shade of grey' do
      subject(:comparison) { described_class.new(rom_path:, picture_path:) }

      before do
        File.binwrite(rom_path, RomImage.with_program([[0x40], [0x18, 0xFD]], length: 2))
        ChunkyPNG::Image.new(160, 144, ChunkyPNG::Color.rgb(0xFF, 0, 0)).save(picture_path)
      end

      it 'says so' do
        expect { comparison.difference }
          .to raise_error(TestRoms::PictureError, /colours that the console does not have/)
      end
    end

    # LDH ($68), A, with $80 in A; LD A, $1F; LDH ($69), A, twice, for the first colour of the background; LD B, B.
    context 'when the console is a Color' do
      subject(:comparison) { described_class.new(rom_path:, picture_path:, model: Ruby::Gbc::Cgb, frames: 2) }

      before do
        program = [[0x3E, 0x80], [0xE0, 0x68], [0x3E, 0x1F], [0xE0, 0x69], [0x3E, 0x00], [0xE0, 0x69], [0x18, 0xFE]]
        File.binwrite(rom_path, RomImage.with_program(program, length: 7))
        ChunkyPNG::Image.new(160, 144, ChunkyPNG::Color::BLACK).save(picture_path)
      end

      it 'says the colours by their numbers' do
        expect(comparison.difference)
          .to eq('pixels that differ: 23040. The first, in column 0 of line 0, is #ff0000 and should be #000000')
      end
    end

    # LD A, $FF; LDH ($47), A; and an endless jump.
    context 'when the ROM does not say that it ends' do
      subject(:comparison) { described_class.new(rom_path:, picture_path:, frames: 2) }

      before do
        program = [[0x3E, 0xFF], [0xE0, 0x47], [0x18, 0xFE]]
        File.binwrite(rom_path, RomImage.with_program(program, length: 3))
        ChunkyPNG::Image.new(160, 144, ChunkyPNG::Color::BLACK).save(picture_path)
      end

      it('compares the picture after so many frames') { expect(comparison.difference).to be_nil }
    end

    # LDH A, ($00); AND $01; LDH ($47), A; and back to the start. The bit is 0 while A is held, and then the palette makes
    # everything white. Until then the background is light grey.
    context 'when the ROM waits for a button' do
      subject(:comparison) { described_class.new(rom_path:, picture_path:, frames: 4).pressing(script) }

      let(:script) { Ruby::Gbc::Joypad::Script.parse('[{ frame: 2, held: [a] }]') }

      before do
        File.binwrite(rom_path, RomImage.with_program([[0xF0, 0x00], [0xE6, 0x01], [0xE0, 0x47], [0x18, 0xF8]]))
        ChunkyPNG::Image.new(160, 144, ChunkyPNG::Color::WHITE).save(picture_path)
      end

      it('holds it from the frame of the script') { expect(comparison.difference).to be_nil }
    end

    context 'when the ROM should end with LD B, B, and never does' do
      subject(:comparison) { described_class.new(rom_path:, picture_path:, limit_in_frames: 2) }

      before { File.binwrite(rom_path, RomImage.with_program([[0x18, 0xFE]], length: 1)) }

      it('says so') { expect(comparison.difference).to eq('the ROM did not end in 2 frames') }
    end
  end

  describe '#save' do
    subject(:comparison) { described_class.new(rom_path:, picture_path:, limit_in_frames: 1) }

    let(:directory) { Dir.mktmpdir }
    let(:rom_path) { File.join(directory, 'line.gb') }
    let(:picture_path) { File.join(directory, 'line.png') }

    before { ChunkyPNG::Image.new(160, 144, ChunkyPNG::Color::BLACK).save(picture_path) }

    after { FileUtils.remove_entry(directory) }

    context 'when the ROM ended' do
      before { File.binwrite(rom_path, RomImage.with_program([[0x40], [0x18, 0xFD]], length: 2)) }

      it 'writes the two pictures as PNG files, and says where', :aggregate_failures do
        paths = comparison.save(File.join(directory, 'pictures'))

        expect(paths.map { |path| File.basename(path) }).to eq(['line-ours.png', 'line-expected.png'])
        expect(paths.map { |path| ChunkyPNG::Image.from_file(path)[0, 0] })
          .to eq([ChunkyPNG::Color::WHITE, ChunkyPNG::Color::BLACK])
      end
    end

    context 'when the ROM did not end' do
      before { File.binwrite(rom_path, RomImage.with_program([[0x18, 0xFE]], length: 1)) }

      it 'writes only the expected one' do
        expect(comparison.save(directory)).to eq([File.join(directory, 'line-expected.png')])
      end
    end
  end
end

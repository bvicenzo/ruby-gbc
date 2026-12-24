# frozen_string_literal: true

# https://gbdev.io/pandocs/OAM.html. X is the column of the screen plus 8, so the column 0 of the screen is the pixel 8.
# In a pixel, the two lowest bits are the colour number, the next is the palette, and the next says that the background
# goes over it.
RSpec.describe Ruby::Gbc::Ppu::ObjectLine do
  describe '#lay' do
    context 'when the line has no object' do
      subject(:object_line) { described_class.new(video_bytes: VideoMemoryImage.with({}), object_bytes:) }

      let(:object_bytes) { ObjectMemoryImage.with }

      it 'has only transparent pixels', :aggregate_failures do
        object_line.lay(ObjectSearchResult.of(object_bytes))

        expect(object_line).to be_empty
        expect(object_line.pixels).to all(eq(0))
      end
    end

    # The first row of the tile 1 has the colour numbers 0, 1, 2, 3, 3, 2, 1, 1.
    context 'when the line has an object' do
      subject(:object_line) { described_class.new(video_bytes:, object_bytes:) }

      let(:video_bytes) { VideoMemoryImage.with(0x8010 => [0b0101_1011, 0b0011_1100]) }
      let(:object_bytes) { ObjectMemoryImage.with([16, 8 + 20, 1, 0]) }

      it 'has the colour numbers of its row in its columns, and nothing in the others', :aggregate_failures do
        object_line.lay(ObjectSearchResult.of(object_bytes))

        expect(object_line).not_to be_empty
        expect(object_line.pixels[8 + 18, 12]).to eq([0, 0, 0, 1, 2, 3, 3, 2, 1, 1, 0, 0])
      end

      it 'has nothing left of it in the next line' do
        object_line.lay(ObjectSearchResult.of(object_bytes))
        object_line.lay(ObjectSearchResult.of(object_bytes, line: 100))

        expect(object_line).to be_empty.and have_attributes(pixels: all(eq(0)))
      end

      it 'creates no object' do
        found = ObjectSearchResult.of(object_bytes)
        # The first line has nothing to clear, so it does less than the others.
        object_line.lay(found)

        expect { object_line.lay(found) }.to allocate_nothing
      end
    end

    context 'when the row is not the first of the object' do
      subject(:object_line) { described_class.new(video_bytes:, object_bytes:) }

      let(:video_bytes) { VideoMemoryImage.with(0x8010 => ([0] * 6) + [0xFF, 0x00]) }
      let(:object_bytes) { ObjectMemoryImage.with([16, 8, 1, 0]) }

      it 'has that row of the tile' do
        object_line.lay(ObjectSearchResult.of(object_bytes, line: 3))

        expect(object_line.pixels[8, 8]).to all(eq(1))
      end
    end

    context 'when the object is flipped from side to side' do
      subject(:object_line) { described_class.new(video_bytes:, object_bytes:) }

      let(:video_bytes) { VideoMemoryImage.with(0x8010 => [0b0101_1011, 0b0011_1100]) }
      let(:object_bytes) { ObjectMemoryImage.with([16, 8, 1, 0b0010_0000]) }

      it 'has the pixels from the last to the first' do
        object_line.lay(ObjectSearchResult.of(object_bytes))

        expect(object_line.pixels[8, 8]).to eq([1, 1, 2, 3, 3, 2, 1, 0])
      end
    end

    context 'when the object is flipped upside down' do
      subject(:object_line) { described_class.new(video_bytes:, object_bytes:) }

      let(:video_bytes) { VideoMemoryImage.with(0x8010 => ([0] * 10) + [0xFF, 0x00]) }
      let(:object_bytes) { ObjectMemoryImage.with([16, 8, 1, 0b0100_0000]) }

      it 'counts the rows from the bottom' do
        object_line.lay(ObjectSearchResult.of(object_bytes, line: 2))

        expect(object_line.pixels[8, 8]).to all(eq(1))
      end
    end

    context 'when the object uses the second palette' do
      subject(:object_line) { described_class.new(video_bytes:, object_bytes:) }

      let(:video_bytes) { VideoMemoryImage.with(0x8010 => [0b1010_1010, 0x00]) }
      let(:object_bytes) { ObjectMemoryImage.with([16, 8, 1, 0b0001_0000]) }

      it 'says it in each pixel that is not transparent' do
        object_line.lay(ObjectSearchResult.of(object_bytes))

        expect(object_line.pixels[8, 8]).to eq([0b0101, 0] * 4)
      end
    end

    context 'when the background goes over the object' do
      subject(:object_line) { described_class.new(video_bytes:, object_bytes:) }

      let(:video_bytes) { VideoMemoryImage.with(0x8010 => [0b1010_1010, 0x00]) }
      let(:object_bytes) { ObjectMemoryImage.with([16, 8, 1, 0b1000_0000]) }

      it 'says it in each pixel that is not transparent' do
        object_line.lay(ObjectSearchResult.of(object_bytes))

        expect(object_line.pixels[8, 8]).to eq([0b1001, 0] * 4)
      end
    end

    # The tile 1 has only the colour number 1, and the tile 2 has the 2 in every other pixel.
    context 'when one object is over another' do
      subject(:object_line) { described_class.new(video_bytes:, object_bytes:) }

      let(:video_bytes) { VideoMemoryImage.with(0x8010 => [0xFF, 0x00], 0x8020 => [0x00, 0b1010_1010]) }
      let(:object_bytes) { ObjectMemoryImage.with([16, 12, 1, 0], [16, 8, 2, 0]) }

      it 'has the one in front, and the other through its transparent pixels' do
        object_line.lay(ObjectSearchResult.of(object_bytes))

        expect(object_line.pixels[8, 12]).to eq([2, 0, 2, 0, 2, 1, 2, 1, 1, 1, 1, 1])
      end
    end

    # https://gbdev.io/pandocs/OAM.html#interaction-with-bg-over-obj-flag
    context 'when an object behind the background is in front of one that is not' do
      subject(:object_line) { described_class.new(video_bytes:, object_bytes:) }

      let(:video_bytes) { VideoMemoryImage.with(0x8010 => [0xFF, 0x00], 0x8020 => [0x00, 0xFF]) }
      let(:object_bytes) { ObjectMemoryImage.with([16, 8, 1, 0b1000_0000], [16, 8, 2, 0]) }

      it 'hides it all the same' do
        object_line.lay(ObjectSearchResult.of(object_bytes))

        expect(object_line.pixels[8, 8]).to all(eq(0b1001))
      end
    end

    context 'when the object goes over a side of the screen' do
      subject(:object_line) { described_class.new(video_bytes:, object_bytes:) }

      let(:video_bytes) { VideoMemoryImage.with(0x8010 => [0b0101_1011, 0b0011_1100]) }
      let(:object_bytes) { ObjectMemoryImage.with([16, 3, 1, 0], [16, 8 + 157, 1, 0]) }

      it 'has the part that is on the screen', :aggregate_failures do
        object_line.lay(ObjectSearchResult.of(object_bytes))

        expect(object_line.pixels[8, 4]).to eq([2, 1, 1, 0])
        expect(object_line.pixels[8 + 156, 4]).to eq([0, 0, 1, 2])
      end
    end

    # https://gbdev.io/pandocs/OAM.html#byte-1--x-position: from the X of 168 on, nothing is on the screen.
    context 'when only the first pixel of the object is on the screen' do
      subject(:object_line) { described_class.new(video_bytes:, object_bytes:) }

      let(:video_bytes) { VideoMemoryImage.with(0x8010 => [0xFF, 0x00]) }
      let(:object_bytes) { ObjectMemoryImage.with([16, 167, 1, 0]) }

      it 'has it in the last column' do
        object_line.lay(ObjectSearchResult.of(object_bytes))

        expect(object_line.pixels[8 + 158, 2]).to eq([0, 1])
      end
    end

    context 'when the object is out of the screen' do
      subject(:object_line) { described_class.new(video_bytes:, object_bytes:) }

      let(:video_bytes) { VideoMemoryImage.with(0x8010 => [0xFF, 0xFF]) }
      let(:object_bytes) { ObjectMemoryImage.with([16, 0, 1, 0], [16, 168, 1, 0], [16, 255, 1, 0]) }

      it 'has nothing in the columns of the screen' do
        object_line.lay(ObjectSearchResult.of(object_bytes))

        expect(object_line.pixels[8, 160]).to all(eq(0))
      end
    end

    # https://gbdev.io/pandocs/OAM.html#byte-2--tile-index: the tile of a tall object is the even one, and the next.
    context 'when the objects are tall' do
      subject(:object_line) { described_class.new(video_bytes:, object_bytes:) }

      let(:video_bytes) do
        VideoMemoryImage.with(0x8020 => VideoMemoryImage.tile(0xFF, 0x00), 0x8030 => VideoMemoryImage.tile(0x00, 0xFF))
      end
      let(:object_bytes) { ObjectMemoryImage.with([16, 8, 3, 0], [16, 16, 2, 0b0100_0000]) }

      it 'has the even tile in the first 8 rows, or in the last if it is upside down', :aggregate_failures do
        object_line.lay(ObjectSearchResult.of(object_bytes, line: 7, tall: true))

        expect(object_line.pixels[8, 8]).to all(eq(1))
        expect(object_line.pixels[16, 8]).to all(eq(2))
      end

      it 'has the odd one in the others', :aggregate_failures do
        object_line.lay(ObjectSearchResult.of(object_bytes, line: 8, tall: true))

        expect(object_line.pixels[8, 8]).to all(eq(2))
        expect(object_line.pixels[16, 8]).to all(eq(1))
      end
    end

    # The search finds the row 12 while the objects are tall, and then they are not.
    context 'when the objects are not tall any more after the search' do
      subject(:object_line) { described_class.new(video_bytes:, object_bytes:) }

      let(:video_bytes) { VideoMemoryImage.with(0x8010 => ([0] * 8) + [0xFF, 0x00]) }
      let(:object_bytes) { ObjectMemoryImage.with([16, 8, 1, 0]) }

      it 'counts the rows from 0 again after the 8' do
        search = ObjectSearchResult.of(object_bytes, line: 12, tall: true)
        search.tall = false
        object_line.lay(search)

        expect(object_line.pixels[8, 8]).to all(eq(1))
      end
    end
  end

  # The object is in the columns 20 to 27.
  describe '#free?' do
    subject(:object_line) { described_class.new(video_bytes: VideoMemoryImage.with({}), object_bytes:) }

    let(:object_bytes) { ObjectMemoryImage.with([16, 8 + 20, 1, 0]) }

    before { object_line.lay(ObjectSearchResult.of(object_bytes)) }

    it 'says no for the 8 columns from each that has it, or that comes up to it', :aggregate_failures do
      expect(object_line).not_to be_free(13)
      expect(object_line).not_to be_free(20)
      expect(object_line).not_to be_free(27)
    end

    it 'says yes for the 8 columns from each that is far from it', :aggregate_failures do
      expect(object_line).to be_free(0)
      expect(object_line).to be_free(8)
      expect(object_line).to be_free(32)
      expect(object_line).to be_free(152)
    end
  end
end

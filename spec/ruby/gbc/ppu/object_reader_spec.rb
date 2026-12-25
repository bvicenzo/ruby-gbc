# frozen_string_literal: true

# https://gbdev.io/pandocs/OAM.html, and the table of plans/14-mode-3-timing.md: the reading of an object takes 6 dots,
# and its last byte comes at the start of the next. X is the column of the screen plus 8.
RSpec.describe Ruby::Gbc::Ppu::ObjectReader do
  describe '#start_line' do
    subject(:reader) { described_class.new(video_bytes:, object_bytes:, line: Ruby::Gbc::Ppu::ObjectLine.new) }

    let(:video_bytes) { VideoMemoryImage.with({}) }
    let(:object_bytes) { ObjectMemoryImage.with([16, 40, 1, 0], [16, 30, 1, 0]) }

    it 'has the leftmost of the objects that were found as the next' do
      reader.start_line(ObjectSearchResult.of(object_bytes))

      expect(reader).to have_attributes(next_column: 30, reading?: false)
    end

    it 'has none if nothing was found' do
      reader.start_line(ObjectSearchResult.of(object_bytes, line: 100))

      expect(reader.next_column).to eq(described_class::NO_COLUMN)
    end
  end

  describe '#look_at' do
    subject(:reader) { described_class.new(video_bytes:, object_bytes:, line: Ruby::Gbc::Ppu::ObjectLine.new) }

    let(:video_bytes) { VideoMemoryImage.with({}) }
    let(:object_bytes) { ObjectMemoryImage.with([16, 30, 1, 0], [16, 40, 1, 0]) }

    before { reader.start_line(ObjectSearchResult.of(object_bytes)) }

    it 'starts to read the object of that column' do
      expect { reader.look_at(30) }.to change(reader, :reading?).from(false).to(true)
    end

    it 'reads nothing before the first' do
      expect { reader.look_at(29) }.not_to change(reader, :reading?).from(false)
    end

    it 'forgets the objects whose column has passed', :aggregate_failures do
      expect { reader.look_at(35) }.to change(reader, :next_column).from(30).to(40)
      expect(reader).not_to be_reading
    end

    # https://gbdev.io/pandocs/LCDC.html#lcdc1--obj-enable
    it 'reads nothing with the objects off' do
      reader.enabled = false

      expect { reader.look_at(30) }.not_to change(reader, :reading?).from(false)
    end
  end

  # The low byte of the object has the pixels, and the high one comes in `finish`.
  describe '#read_rest' do
    subject(:reader) { described_class.new(video_bytes:, object_bytes:, line:) }

    let(:line) { Ruby::Gbc::Ppu::ObjectLine.new }
    let(:video_bytes) { VideoMemoryImage.with(0x8010 => [0b1111_0000, 0b0000_0000]) }
    let(:object_bytes) { ObjectMemoryImage.with([16, 28, 1, 0]) }

    before do
      reader.start_line(ObjectSearchResult.of(object_bytes))
      reader.look_at(28)
    end

    it 'reads the whole object when nothing was read', :aggregate_failures do
      expect { reader.read_rest }.to change(reader, :dots_left).from(6).to(0)
      expect(reader).not_to be_reading
      expect { reader.finish }.to change { line.pixels[28, 8] }.from([0] * 8).to([1, 1, 1, 1, 0, 0, 0, 0])
    end

    it 'goes on from the dots that are over', :aggregate_failures do
      3.times { reader.advance }

      expect { reader.read_rest }.to change(reader, :dots_left).from(3).to(0)
      expect { reader.finish }.to change { line.pixels[28, 8] }.from([0] * 8).to([1, 1, 1, 1, 0, 0, 0, 0])
    end
  end

  describe '#advance' do
    subject(:reader) { described_class.new(video_bytes:, object_bytes:, line:) }

    let(:line) { Ruby::Gbc::Ppu::ObjectLine.new }
    let(:video_bytes) { VideoMemoryImage.with(0x8010 => [0b0101_1011, 0b0011_1100]) }
    let(:object_bytes) { ObjectMemoryImage.with([16, 28, 1, 0], [16, 28, 1, 0]) }

    before do
      reader.start_line(ObjectSearchResult.of(object_bytes))
      reader.look_at(28)
    end

    it 'ends in the 6th dot, and the next object may be read then', :aggregate_failures do
      5.times { reader.advance }

      expect { reader.advance }.to change(reader, :reading?).from(true).to(false)
      expect { reader.look_at(28) }.to change(reader, :reading?).to(true)
    end

    it 'lays the object when it is finished', :aggregate_failures do
      6.times { reader.advance }

      expect { reader.finish }.to change(line, :empty?).from(true).to(false)
      expect(line.pixels[28, 8]).to eq([0, 1, 2, 3, 3, 2, 1, 1])
    end

    # The first line has nothing to clear, so it is not one of the two that the matcher runs.
    it 'creates no object of Ruby' do
      search = ObjectSearchResult.of(object_bytes)
      read_line = -> {
        reader.start_line(search)
        reader.look_at(28)
        6.times { reader.advance }
        reader.finish
      }
      read_line.call

      expect { read_line.call }.to allocate_nothing
    end
  end

  # When each byte is read, told by what changes in that moment.
  describe '#finish' do
    context 'when the bytes of the object change while it is read' do
      subject(:reader) { described_class.new(video_bytes:, object_bytes:, line:) }

      let(:line) { Ruby::Gbc::Ppu::ObjectLine.new }
      let(:video_bytes) { VideoMemoryImage.with(0x8010 => [0xFF, 0x00], 0x8020 => [0x00, 0xFF]) }
      let(:object_bytes) { ObjectMemoryImage.with([16, 28, 1, 0]) }

      before do
        reader.start_line(ObjectSearchResult.of(object_bytes))
        reader.look_at(28)
      end

      it 'uses the tile of the dot 1' do
        reader.advance
        object_bytes[2] = 2
        5.times { reader.advance }
        reader.finish

        expect(line.pixels[28, 8]).to all(eq(2))
      end

      it 'does not use one that comes after it' do
        2.times { reader.advance }
        object_bytes[2] = 2
        4.times { reader.advance }
        reader.finish

        expect(line.pixels[28, 8]).to all(eq(1))
      end
    end

    # The tile 2 and the 3 are the two of a tall object. The row 3 of the first has the colour number 1, and that of the
    # second the 2. The object is upside down, so with tall objects the row 12 is in the first.
    context 'when the size of the objects changes while one is read' do
      subject(:reader) { described_class.new(video_bytes:, object_bytes:, line:) }

      let(:line) { Ruby::Gbc::Ppu::ObjectLine.new }
      let(:video_bytes) do
        VideoMemoryImage.with(0x8020 => VideoMemoryImage.tile(0xFF, 0x00), 0x8030 => VideoMemoryImage.tile(0x00, 0xFF))
      end
      let(:object_bytes) { ObjectMemoryImage.with([16, 28, 3, 0]) }
      let(:search) { ObjectSearchResult.of(object_bytes) }

      before do
        reader.start_line(search)
        reader.look_at(28)
      end

      it 'uses the size of the dot 4 for the low byte, and that of the end for the high one', :aggregate_failures do
        4.times { reader.advance }
        search.tall = true
        2.times { reader.advance }
        search.tall = false
        reader.finish

        expect(line.pixels[28, 8]).to all(eq(3))
      end

      it 'uses the size that there was if it changes after both' do
        6.times { reader.advance }
        reader.finish
        search.tall = true

        expect(line.pixels[28, 8]).to all(eq(2))
      end
    end

    context 'when the row is not the first of the object' do
      subject(:reader) { described_class.new(video_bytes:, object_bytes:, line:) }

      let(:line) { Ruby::Gbc::Ppu::ObjectLine.new }
      let(:video_bytes) { VideoMemoryImage.with(0x8010 => ([0] * 6) + [0xFF, 0x00]) }
      let(:object_bytes) { ObjectMemoryImage.with([16, 28, 1, 0], [16 - 1, 40, 1, 0b0100_0000]) }

      before { reader.start_line(ObjectSearchResult.of(object_bytes, line: 3)) }

      it 'reads that row of the tile, or counts from the bottom if it is upside down', :aggregate_failures do
        [28, 40].each do |column|
          reader.look_at(column)
          6.times { reader.advance }
          reader.finish
        end

        expect(line.pixels[28, 8]).to all(eq(1))
        expect(line.pixels[40, 8]).to all(eq(1))
      end
    end

    # https://gbdev.io/pandocs/OAM.html#byte-2--tile-index: the tile of a tall object is the even one, and the next.
    context 'when the objects are tall' do
      subject(:reader) { described_class.new(video_bytes:, object_bytes:, line:) }

      let(:line) { Ruby::Gbc::Ppu::ObjectLine.new }
      let(:video_bytes) do
        VideoMemoryImage.with(0x8020 => VideoMemoryImage.tile(0xFF, 0x00), 0x8030 => VideoMemoryImage.tile(0x00, 0xFF))
      end
      let(:object_bytes) { ObjectMemoryImage.with([16, 28, 3, 0], [16, 40, 2, 0b0100_0000]) }

      before { reader.start_line(ObjectSearchResult.of(object_bytes, line: 7, tall: true)) }

      it 'has the even tile in the first 8 rows, or the odd one if it is upside down', :aggregate_failures do
        [28, 40].each do |column|
          reader.look_at(column)
          6.times { reader.advance }
          reader.finish
        end

        expect(line.pixels[28, 8]).to all(eq(1))
        expect(line.pixels[40, 8]).to all(eq(2))
      end
    end

    context 'when no object was read' do
      subject(:reader) { described_class.new(video_bytes:, object_bytes:, line:) }

      let(:line) { Ruby::Gbc::Ppu::ObjectLine.new }
      let(:video_bytes) { VideoMemoryImage.with(0x8000 => [0xFF, 0xFF]) }
      let(:object_bytes) { ObjectMemoryImage.with }

      it('lays nothing') { expect { reader.finish }.not_to change(line, :empty?).from(true) }
    end
  end

  # SameBoy (object_fetch_aborted, https://github.com/LIJI32/SameBoy/blob/master/Core/display.c).
  describe '#enabled=' do
    subject(:reader) { described_class.new(video_bytes:, object_bytes:, line:) }

    let(:line) { Ruby::Gbc::Ppu::ObjectLine.new }
    let(:video_bytes) { VideoMemoryImage.with(0x8010 => [0xFF, 0xFF]) }
    let(:object_bytes) { ObjectMemoryImage.with([16, 28, 1, 0]) }

    before do
      reader.start_line(ObjectSearchResult.of(object_bytes))
      reader.look_at(28)
      3.times { reader.advance }
    end

    it 'gives up the object that is being read when the objects go off', :aggregate_failures do
      expect { reader.enabled = false }.to change(reader, :reading?).from(true).to(false)
      expect { reader.finish }.not_to change(line, :empty?).from(true)
    end

    it 'goes on with it when they stay on' do
      expect { reader.enabled = true }.not_to change(reader, :reading?).from(true)
    end
  end
end

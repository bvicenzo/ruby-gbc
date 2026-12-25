# frozen_string_literal: true

# https://gbdev.io/pandocs/pixel_fifo.html, and the table of plans/14-mode-3-timing.md. Each `advance` is one dot. The
# background has the tiles 0 to 3 in turns, each of one colour number, which is its own.
RSpec.describe Ruby::Gbc::Ppu::PixelQueue do
  describe '#start_line' do
    subject(:queue) { described_class.new(Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.stripes)) }

    it 'has 8 pixels that come from no tile, and a tile that starts to be read', :aggregate_failures do
      queue.start_line

      expect(queue).not_to be_empty
      expect(queue).to be_tile_starting
      expect(Array.new(8) { queue.take }).to all(eq(0))
      expect(queue).to be_empty
    end
  end

  describe '#restart' do
    subject(:queue) { described_class.new(Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.stripes)) }

    it 'has nothing, and a tile that starts to be read', :aggregate_failures do
      queue.start_line
      3.times { queue.advance(0, 1) }
      queue.restart

      expect(queue).to be_empty
      expect(queue).to be_tile_starting
    end
  end

  # The position 1 is in the tile 0, so the tile that is read is the one after it.
  describe '#advance' do
    context 'when the queue has pixels' do
      subject(:queue) { described_class.new(Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.stripes)) }

      before { queue.start_line }

      it 'keeps the row of the tile until there are none', :aggregate_failures do
        20.times { queue.advance(0, 1) }

        expect(queue).not_to be_fill_due
        8.times { queue.take }
        expect(queue).to be_fill_due
      end
    end

    context 'when the queue is empty' do
      subject(:queue) { described_class.new(Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.stripes)) }

      before { queue.restart }

      it 'has the row of the tile after 6 dots', :aggregate_failures do
        5.times { queue.advance(0, 1) }

        expect(queue).not_to be_fill_due
        queue.advance(0, 1)
        expect(queue).to be_fill_due
      end
    end

    # Each read counts in its second dot: the 1, the 3 and the 5.
    context 'when what the tile depends on changes' do
      subject(:queue) { described_class.new(fetcher) }

      let(:fetcher) { instance_double(Ruby::Gbc::Ppu::BackgroundFetcher, fetch_low: nil, fetch_high: nil) }

      before do
        allow(fetcher).to receive(:fetch_tile)
        queue.restart
      end

      it 'reads the number in the dot 1, for the position of the dot 0', :aggregate_failures do
        queue.advance(5, 40)
        expect(fetcher).not_to have_received(:fetch_tile)

        queue.advance(5, 41)
        expect(fetcher).to have_received(:fetch_tile).with(5, 40)
      end

      it 'reads the low byte in the dot 3', :aggregate_failures do
        3.times { queue.advance(5, 40) }
        expect(fetcher).not_to have_received(:fetch_low)

        queue.advance(5, 40)
        expect(fetcher).to have_received(:fetch_low).with(5)
      end

      it 'reads the high byte in the dot 5', :aggregate_failures do
        5.times { queue.advance(5, 40) }
        expect(fetcher).not_to have_received(:fetch_high)

        queue.advance(5, 40)
        expect(fetcher).to have_received(:fetch_high).with(5)
      end
    end
  end

  describe '#fill' do
    subject(:queue) { described_class.new(Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.stripes)) }

    before do
      queue.restart
      6.times { queue.advance(0, 1) }
    end

    it 'has the 8 pixels of the tile, and another starts to be read', :aggregate_failures do
      queue.fill

      expect(queue).to be_tile_starting
      expect(Array.new(8) { queue.take }).to all(eq(1))
      expect(queue).to be_empty
    end
  end

  describe '#fill_with_gap' do
    subject(:queue) { described_class.new(Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.stripes)) }

    before do
      queue.restart
      6.times { queue.advance(0, 1) }
    end

    it 'has one pixel of the colour number 0, and the row of the tile still waits', :aggregate_failures do
      queue.fill_with_gap

      expect(queue.take).to eq(0)
      expect(queue).to be_empty.and be_fill_due
    end
  end

  describe '#dots_until_row' do
    subject(:queue) { described_class.new(Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.stripes)) }

    it 'is how many dots the fetcher still takes', :aggregate_failures do
      queue.restart

      expect(queue.dots_until_row).to eq(6)
      expect { 5.times { queue.advance(0, 1) } }.to change(queue, :dots_until_row).to(1)
    end
  end

  # The queue has pixels, and an object is allowed from the dot 5 of the tile on.
  describe '#dots_until_object_allowed' do
    subject(:queue) { described_class.new(Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.stripes)) }

    it 'is how many dots the object still waits', :aggregate_failures do
      queue.start_line

      expect(queue.dots_until_object_allowed).to eq(5)
      expect { 4.times { queue.advance(0, 1) } }.to change(queue, :dots_until_object_allowed).to(1)
    end

    it 'is none when it is allowed', :aggregate_failures do
      queue.start_line
      5.times { queue.advance(0, 1) }
      expect(queue.dots_until_object_allowed).to eq(0)

      expect { 5.times { queue.advance(0, 1) } }.not_to change(queue, :dots_until_object_allowed)
    end
  end

  # An object can only be read when the tile is.
  describe '#object_allowed?' do
    context 'when the queue is empty' do
      subject(:queue) { described_class.new(Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.stripes)) }

      it 'is false, whatever the tile' do
        queue.restart
        6.times { queue.advance(0, 1) }

        expect(queue).not_to be_object_allowed
      end
    end

    context 'when the queue has pixels' do
      subject(:queue) { described_class.new(Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.stripes)) }

      it 'is true from the dot 5 of the tile on', :aggregate_failures do
        queue.start_line
        4.times { queue.advance(0, 1) }

        expect(queue).not_to be_object_allowed
        queue.advance(0, 1)
        expect(queue).to be_object_allowed
      end
    end
  end

  # The tile of the stripes that comes after the first pixels is the 1.
  describe '#advance_by' do
    context 'when the dots do not get to the row' do
      subject(:queue) { described_class.new(Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.stripes)) }

      before { queue.restart }

      it 'leaves the others for later', :aggregate_failures do
        queue.advance_by(4, 0, 1)
        queue.advance(0, 1)
        expect(queue).not_to be_fill_due

        queue.advance(0, 1)
        expect(queue).to be_fill_due
        expect { queue.fill }.to change(queue, :pixels).from(0).to(0b01_01_01_01_01_01_01_01)
      end
    end

    context 'when the dots get to the row' do
      subject(:queue) { described_class.new(Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.stripes)) }

      before { queue.restart }

      it 'has it when no dot had gone' do
        queue.advance_by(6, 0, 1)

        expect { queue.fill }.to change(queue, :pixels).from(0).to(0b01_01_01_01_01_01_01_01)
      end

      it 'reads the tile of the position of the first dot', :aggregate_failures do
        queue.advance(0, 1)
        queue.advance_by(9, 0, 9)

        expect(queue).to be_fill_due
        expect { queue.fill }.to change(queue, :pixels).from(0).to(0b01_01_01_01_01_01_01_01)
      end
    end

    context 'when some of the reads are already done' do
      subject(:queue) { described_class.new(fetcher) }

      let(:fetcher) do
        instance_double(Ruby::Gbc::Ppu::BackgroundFetcher, fetch_tile: nil, fetch_low: nil, fetch_high: nil)
      end

      before { queue.restart }

      it 'reads the two bytes after the number', :aggregate_failures do
        2.times { queue.advance(5, 40) }
        queue.advance_by(4, 5, 42)

        expect(fetcher).to have_received(:fetch_tile).once
        expect(fetcher).to have_received(:fetch_low).with(5).once
        expect(fetcher).to have_received(:fetch_high).with(5).once
      end

      it 'reads only the high byte after the low one', :aggregate_failures do
        4.times { queue.advance(5, 40) }
        queue.advance_by(2, 5, 44)

        expect(fetcher).to have_received(:fetch_low).once
        expect(fetcher).to have_received(:fetch_high).with(5).once
      end

      it 'reads nothing after the row' do
        6.times { queue.advance(5, 40) }
        queue.advance_by(2, 5, 46)

        expect(fetcher).to have_received(:fetch_high).once
      end
    end
  end

  describe '#drop' do
    subject(:queue) { described_class.new(Ruby::Gbc::Ppu::BackgroundFetcher.new(video_bytes)) }

    let(:video_bytes) { VideoMemoryImage.with(0x8000 => [0b0101_1011, 0b0011_1100]) }

    before do
      queue.advance_by(6, 0, 1)
      queue.fill
    end

    it 'takes the first pixels out', :aggregate_failures do
      queue.drop(3)

      expect(queue.size).to eq(5)
      expect(Array.new(5) { queue.take }).to eq([3, 3, 2, 1, 1])
    end

    it 'can take them all' do
      queue.drop(8)

      expect(queue).to be_empty
    end
  end

  describe '#next_tile' do
    subject(:queue) { described_class.new(Ruby::Gbc::Ppu::BackgroundFetcher.new(VideoMemoryImage.stripes)) }

    it 'has the row of the next tile at once' do
      queue.start_line

      expect { queue.next_tile(0, 9) }.to change(queue, :pixels).from(0).to(0b10_10_10_10_10_10_10_10)
    end
  end
end

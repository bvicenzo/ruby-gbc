# frozen_string_literal: true

# The fetcher of the Color chooses the column of a tile with one pixel less than that of the DMG, unless the queue still
# has its 8 pixels. No document says so. Mealybug's `m3_scx_low_3_bits` and `m3_scx_high_5_bits` for the CPU CGB C, and
# Gambatte's `scx_during_m3`, show it.
RSpec.describe Ruby::Gbc::Cgb::PixelQueue do
  describe '#advance' do
    subject(:queue) { described_class.new(fetcher) }

    let(:fetcher) { instance_double(Ruby::Gbc::Cgb::BackgroundFetcher, fetch_tile: nil) }

    context 'when the queue has its 8 pixels' do
      it 'reads the tile for the position of the dot 0' do
        queue.start_line
        queue.advance(5, 40)
        queue.advance(5, 41)

        expect(fetcher).to have_received(:fetch_tile).with(5, 40)
      end
    end

    context 'when a pixel has left the queue' do
      it 'reads it for the position before' do
        queue.start_line
        queue.take
        queue.advance(5, 40)
        queue.advance(5, 41)

        expect(fetcher).to have_received(:fetch_tile).with(5, 39)
      end
    end
  end

  # It gives the same as the dots one by one.
  describe '#advance_by' do
    subject(:queue) { described_class.new(fetcher) }

    let(:fetcher) { instance_double(Ruby::Gbc::Cgb::BackgroundFetcher, fetch_row: nil) }

    context 'when the queue has its 8 pixels' do
      it 'reads the tile for the position given' do
        queue.start_line
        queue.advance_by(6, 5, 40)

        expect(fetcher).to have_received(:fetch_row).with(5, 40)
      end
    end

    context 'when a pixel has left the queue' do
      it 'reads it for the position before' do
        queue.start_line
        queue.take
        queue.advance_by(6, 5, 40)

        expect(fetcher).to have_received(:fetch_row).with(5, 39)
      end
    end
  end

  describe '#next_tile' do
    subject(:queue) { described_class.new(fetcher) }

    let(:fetcher) { instance_double(Ruby::Gbc::Cgb::BackgroundFetcher) }

    before { allow(fetcher).to receive(:fetch_row).with(5, 39).and_return(0b01_01_01_01_01_01_01_01) }

    it 'reads the whole tile for the position before' do
      expect { queue.next_tile(5, 40) }.to change(queue, :pixels).to(0b01_01_01_01_01_01_01_01)
    end
  end
end

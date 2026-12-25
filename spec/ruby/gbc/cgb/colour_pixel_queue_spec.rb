# frozen_string_literal: true

# The attributes of a tile go with its pixels: the fetcher reads those of the next tile while these come out
# (https://gbdev.io/pandocs/pixel_fifo.html).
RSpec.describe Ruby::Gbc::Cgb::ColourPixelQueue do
  describe '#fill' do
    subject(:queue) { described_class.new(fetcher, mixer) }

    let(:fetcher) { instance_double(Ruby::Gbc::Cgb::BackgroundFetcher, row: 0b01_01_01_01_01_01_01_01, attributes: 0b101) }
    let(:mixer) { instance_double(Ruby::Gbc::Cgb::PixelMixer, :tile_attributes= => nil) }

    it 'has the 8 pixels of the tile, and tells the mixer its attributes', :aggregate_failures do
      expect { queue.fill }.to change(queue, :pixels).to(0b01_01_01_01_01_01_01_01)
      expect(mixer).to have_received(:tile_attributes=).with(0b101)
    end
  end

  describe '#next_tile' do
    subject(:queue) { described_class.new(fetcher, mixer) }

    let(:fetcher) do
      instance_double(Ruby::Gbc::Cgb::BackgroundFetcher, fetch_row: 0b01_01_01_01_01_01_01_01, attributes: 0b101)
    end
    let(:mixer) { instance_double(Ruby::Gbc::Cgb::PixelMixer, :tile_attributes= => nil) }

    it 'has the 8 pixels of the tile, and tells the mixer its attributes', :aggregate_failures do
      expect { queue.next_tile(5, 40) }.to change(queue, :pixels).to(0b01_01_01_01_01_01_01_01)
      expect(mixer).to have_received(:tile_attributes=).with(0b101)
    end
  end
end

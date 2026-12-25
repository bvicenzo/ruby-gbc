# frozen_string_literal: true

# What the Color does in both of its modes. The rest is as on the DMG.
RSpec.describe Ruby::Gbc::Cgb::ObjectReader do
  describe '#finish' do
    subject(:reader) do
      described_class.new(
        video_bytes: VideoMemoryImage.with(0x8010 => [0b1111_0000, 0b1100_0000]),
        object_bytes:,
        line:,
        fetcher:
      )
    end

    let(:object_bytes) { ObjectMemoryImage.with([16, 28, 1, 0]) }
    let(:line) { Ruby::Gbc::Ppu::ObjectLine.new }
    let(:fetcher) { instance_double(Ruby::Gbc::Cgb::BackgroundFetcher, :last_byte= => nil) }

    before { reader.start_line(ObjectSearchResult.of(object_bytes)) }

    context 'when no object was read' do
      it 'has nothing to tell the fetcher' do
        reader.finish

        expect(fetcher).not_to have_received(:last_byte=)
      end
    end

    context 'when the dots of an object are over' do
      before do
        reader.look_at(28)
        reader.read_rest
      end

      it 'lays its pixels, and leaves its last byte in the way of the fetcher', :aggregate_failures do
        reader.finish

        expect(line.pixels[28, 8]).to eq([3, 3, 1, 1, 0, 0, 0, 0])
        expect(fetcher).to have_received(:last_byte=).with(0b1100_0000)
      end
    end
  end
end

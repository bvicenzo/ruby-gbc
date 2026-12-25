# frozen_string_literal: true

# https://gbdev.io/pandocs/OAM.html#byte-3--attributesflags. The tile 1 of the first bank has the colour number 1 in the
# first pixel, and that of the second has the 2.
RSpec.describe Ruby::Gbc::Cgb::ColourObjectReader do
  describe '#finish' do
    subject(:reader) do
      described_class.new(
        video_bytes: VideoMemoryImage.with_banks({ 0x8010 => [0x80, 0x00] }, { 0x8010 => [0x00, 0x80] }),
        object_bytes:,
        line:,
        fetcher:
      )
    end

    let(:line) { instance_double(Ruby::Gbc::Cgb::ObjectLine, clear: nil, lay: nil) }
    let(:fetcher) { instance_double(Ruby::Gbc::Cgb::BackgroundFetcher, :last_byte= => nil) }

    before do
      reader.start_line(ObjectSearchResult.of(object_bytes))
      reader.look_at(28)
      reader.read_rest
    end

    context 'when the bit of the bank is off' do
      let(:object_bytes) { ObjectMemoryImage.with([16, 28, 1, 0b0000_0010]) }

      it 'lays the tile of the first bank, with the address of the object', :aggregate_failures do
        reader.finish

        expect(line).to have_received(:lay).with(28, 0b01_00_00_00_00_00_00_00, 0b0000_0010, 0)
        expect(fetcher).to have_received(:last_byte=).with(0x00)
      end
    end

    context 'when the bit of the bank is on' do
      let(:object_bytes) { ObjectMemoryImage.with([100, 28, 1, 0], [16, 28, 1, 0b0000_1000]) }

      it 'lays the tile of the second bank, with the address of the object', :aggregate_failures do
        reader.finish

        expect(line).to have_received(:lay).with(28, 0b10_00_00_00_00_00_00_00, 0b0000_1000, 4)
        expect(fetcher).to have_received(:last_byte=).with(0x80)
      end
    end
  end
end

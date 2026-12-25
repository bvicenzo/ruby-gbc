# frozen_string_literal: true

# What the boot ROM does to video RAM: https://gbdev.gg8.se/wiki/articles/Gameboy_Bootstrap_ROM, from $0021 to $0055 and
# from $0095 to $00A7. The logo starts with $CE and $ED, so its first tile has the 4 bits of $C, $E, $E and $D, each
# twice as wide and twice as high.
RSpec.describe Ruby::Gbc::Dmg::BootLogo do
  describe '.video_bytes' do
    let(:video_bytes) { described_class.video_bytes(rom) }
    let(:rom) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build).rom }

    it 'has the size of video RAM, with nothing in the tile 0', :aggregate_failures do
      expect(video_bytes.first(16)).to all(eq(0))
      expect(video_bytes.size).to eq(8192)
    end

    it 'has the logo of the cartridge in the tiles 1 to 24, twice as wide and as high' do
      first_tile = [0b1111_0000, 0b1111_1100, 0b1111_1100, 0b1111_0011].flat_map { |row| [row, 0, row, 0] }

      expect(video_bytes[16, 16]).to eq(first_tile)
    end

    # The last two bytes of the logo are $33 and $3E.
    it 'has the last bytes of the logo in the tile 24' do
      last_tile = [0b0000_1111, 0b0000_1111, 0b0000_1111, 0b1111_1100].flat_map { |row| [row, 0, row, 0] }

      expect(video_bytes[24 * 16, 16]).to eq(last_tile)
    end

    it 'has the registered sign in the tile 25' do
      sign = [0x3C, 0x42, 0xB9, 0xA5, 0xB9, 0xA5, 0x42, 0x3C].flat_map { |row| [row, 0] }

      expect(video_bytes[25 * 16, 16]).to eq(sign)
    end

    # The map starts at $9800, the byte $1800 of video RAM, and has 32 tiles in each row.
    it 'has the tiles in the middle of the screen, in two rows, with the sign after the first', :aggregate_failures do
      expect(video_bytes[0x1800 + (8 * 32), 32]).to eq(([0] * 4) + [*1..12] + [25] + ([0] * 15))
      expect(video_bytes[0x1800 + (9 * 32), 32]).to eq(([0] * 4) + [*13..24] + ([0] * 16))
    end

    it 'has nothing in the other rows of the map, nor in the other tiles' do
      others = video_bytes[(26 * 16)...(0x1800 + (8 * 32))] + video_bytes[(0x1800 + (10 * 32))..]

      expect(others).to all(eq(0))
    end
  end

  describe '.tiles' do
    let(:rom) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build).rom }

    it 'has the same tiles, and nothing in the maps', :aggregate_failures do
      expect(described_class.tiles(rom).first(0x1800)).to eq(described_class.video_bytes(rom).first(0x1800))
      expect(described_class.tiles(rom).last(0x0800)).to all(eq(0))
    end
  end
end

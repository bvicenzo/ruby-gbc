# frozen_string_literal: true

require 'fileutils'
require 'tmpdir'

RSpec.describe Ruby::Gbc::Cartridge::Loader do
  describe '.from_bytes' do
    context 'when the header cannot be read' do
      it 'raises the error of the header' do
        expect { described_class.from_bytes('') }.to raise_error(Ruby::Gbc::Cartridge::InvalidImage)
      end
    end

    context 'when the header can be read' do
      context 'but the image is one byte shorter than the ROM it declares' do
        let(:image) { RomImage.build(rom_size: 0x01, length: 65_535) }

        it 'raises TruncatedImage telling both sizes' do
          expect { described_class.from_bytes(image) }
            .to raise_error(Ruby::Gbc::Cartridge::TruncatedImage, /65535 bytes.* 65536/)
        end
      end

      context 'and the image has exactly the ROM it declares' do
        let(:image) do
          RomImage.build(title: 'TETRIS', rom_size: 0x01, length: 65_536, replaced_bytes: { 0xFFFF => 0xAB })
        end

        it 'has the header and every byte of the ROM, frozen', :aggregate_failures do
          cartridge = described_class.from_bytes(image)

          expect(cartridge.header).to have_attributes(title: 'TETRIS', rom_size: 65_536)
          expect(cartridge.rom).to be_frozen.and eq(image.bytes)
        end
      end

      # As gbmicrotest/mbc1_rom_banks.gb, which declares 32 KiB and has 2 MiB of banks.
      context 'and the image is longer than the ROM it declares' do
        let(:image) { RomImage.build(rom_size: 0x00, length: 65_536, replaced_bytes: { 0xFFFF => 0xAB }) }

        it 'keeps the bytes past the declared size and the size as declared', :aggregate_failures do
          cartridge = described_class.from_bytes(image)

          expect(cartridge.header).to have_attributes(rom_size: 32_768)
          expect(cartridge.rom).to eq(image.bytes)
        end
      end
    end
  end

  describe '.from_file' do
    context 'when the file does not exist' do
      it 'raises the error of Ruby, which names the path' do
        expect { described_class.from_file('/no/such/game.gb') }.to raise_error(Errno::ENOENT, %r{/no/such/game\.gb})
      end
    end

    context 'when the file is a ROM' do
      let(:directory) { Dir.mktmpdir }
      let(:path) { File.join(directory, 'game.gb') }
      let(:image) { RomImage.build(title: 'TETRIS', replaced_bytes: { 0x7FFF => 0xAB }) }

      before { File.binwrite(path, image) }

      after { FileUtils.remove_entry(directory) }

      it 'has the header and every byte of the file', :aggregate_failures do
        cartridge = described_class.from_file(path)

        expect(cartridge.header).to have_attributes(title: 'TETRIS')
        expect(cartridge.rom).to eq(image.bytes)
      end
    end

    # The tag declares one file of the collection, and the example reads all of them: the check of the checksums would
    # take longer than the loading.
    context 'when the files are the ROMs of the test collection', :slow, test_rom: 'dmg-acid2/dmg-acid2.gb' do
      let(:paths) { Dir[File.join(TestRoms::DIRECTORY, '**', '*.{gb,gbc}')] }

      it 'loads all of them, with a valid checksum', :aggregate_failures do
        expect(paths.size).to eq(4_510)
        expect(paths.map { |path| described_class.from_file(path).header }).to all(be_checksum_valid)
      end
    end

    # What each dump holds is in docs/reference-games.md.
    context 'when the file is Pokémon Red', local_rom: 'pokemon-red.gb' do
      let(:mbc3_with_battery) { Ruby::Gbc::Cartridge::Type.new(mapper: :mbc3, features: %i[ram battery]) }

      it 'is an MBC3 cartridge with RAM and a battery, for the DMG' do
        expect(described_class.from_file(local_rom_path('pokemon-red.gb')).header).to have_attributes(
          title: 'POKEMON RED',
          cgb_support: :none,
          type: mbc3_with_battery,
          rom_size: 1_048_576,
          ram_size: 32_768,
          checksum_valid?: true
        )
      end
    end

    context 'when the file is The King of Fighters 95', local_rom: 'king-of-fighters-95.gb' do
      let(:mbc1_alone) { Ruby::Gbc::Cartridge::Type.new(mapper: :mbc1, features: []) }

      it 'is an MBC1 cartridge without RAM, for the DMG' do
        expect(described_class.from_file(local_rom_path('king-of-fighters-95.gb')).header).to have_attributes(
          title: 'NETTOU KOF 95',
          cgb_support: :none,
          type: mbc1_alone,
          rom_size: 524_288,
          ram_size: 0,
          checksum_valid?: true
        )
      end
    end

    context 'when the file is The King of Fighters 96', local_rom: 'king-of-fighters-96.gb' do
      let(:mbc1_alone) { Ruby::Gbc::Cartridge::Type.new(mapper: :mbc1, features: []) }

      it 'is an MBC1 cartridge without RAM, for the DMG' do
        expect(described_class.from_file(local_rom_path('king-of-fighters-96.gb')).header).to have_attributes(
          title: 'NETTOU KOF 96',
          cgb_support: :none,
          type: mbc1_alone,
          rom_size: 524_288,
          ram_size: 0,
          checksum_valid?: true
        )
      end
    end

    context 'when the file is Pokémon Crystal', local_rom: 'pokemon-crystal.gbc' do
      let(:mbc3_with_clock) { Ruby::Gbc::Cartridge::Type.new(mapper: :mbc3, features: %i[clock ram battery]) }

      it 'is an MBC3 cartridge with a clock, RAM and a battery, for the Color alone' do
        expect(described_class.from_file(local_rom_path('pokemon-crystal.gbc')).header).to have_attributes(
          title: 'PM_CRYSTAL',
          cgb_support: :required,
          type: mbc3_with_clock,
          rom_size: 2_097_152,
          ram_size: 32_768,
          checksum_valid?: true
        )
      end
    end
  end
end

# frozen_string_literal: true

# Every field: https://gbdev.io/pandocs/The_Cartridge_Header.html
RSpec.describe Ruby::Gbc::Cartridge::Header do
  describe '.parse' do
    # The header ends at $014F, so an image needs at least $0150 bytes, 336.
    context 'when the image ends before the header does' do
      context 'and it is empty' do
        it 'raises InvalidImage telling the sizes' do
          expect { described_class.parse('') }
            .to raise_error(Ruby::Gbc::Cartridge::InvalidImage, /not a Game Boy ROM: .* 0 bytes.* 336/)
        end
      end

      context 'and only its last byte is missing' do
        let(:image) { RomImage.build.byteslice(0, 0x014F) }

        it 'raises InvalidImage telling the sizes' do
          expect { described_class.parse(image) }
            .to raise_error(Ruby::Gbc::Cartridge::InvalidImage, /not a Game Boy ROM: .* 335 bytes.* 336/)
        end
      end
    end

    context 'when the image has a whole header' do
      context 'but the top half of the logo is wrong' do
        let(:image) { RomImage.build(replaced_bytes: { 0x011B => 0x0F }) }

        it 'raises InvalidImage naming the logo' do
          expect { described_class.parse(image) }
            .to raise_error(Ruby::Gbc::Cartridge::InvalidImage, /not a Game Boy ROM: .*logo/)
        end
      end

      context 'and the top half of the logo is right' do
        context 'but the cartridge type is not documented' do
          let(:image) { RomImage.build(type: 0x04) }

          it 'raises UnsupportedHeader naming the code' do
            expect { described_class.parse(image) }
              .to raise_error(Ruby::Gbc::Cartridge::UnsupportedHeader, 'unknown cartridge type $04')
          end
        end

        # Pan Docs lists $52 to $54 as likely inaccurate, used by no known ROM (decision 10 of plans/01-cartridge-and-header.md).
        context 'but the ROM size is one of the codes known only from unofficial documents' do
          let(:image) { RomImage.build(rom_size: 0x52) }

          it 'raises UnsupportedHeader naming the code' do
            expect { described_class.parse(image) }
              .to raise_error(Ruby::Gbc::Cartridge::UnsupportedHeader, 'unknown ROM size $52')
          end
        end

        context 'but the ROM size is not documented' do
          let(:image) { RomImage.build(rom_size: 0x09) }

          it 'raises UnsupportedHeader naming the code' do
            expect { described_class.parse(image) }
              .to raise_error(Ruby::Gbc::Cartridge::UnsupportedHeader, 'unknown ROM size $09')
          end
        end

        context 'but the RAM size is not documented' do
          let(:image) { RomImage.build(ram_size: 0x06) }

          it 'raises UnsupportedHeader naming the code' do
            expect { described_class.parse(image) }
              .to raise_error(Ruby::Gbc::Cartridge::UnsupportedHeader, 'unknown RAM size $06')
          end
        end

        context 'and every code is documented' do
          # The Color checks only the top half of the logo, $0104-$011B
          # (https://gbdev.io/pandocs/The_Cartridge_Header.html#0104-0133--nintendo-logo).
          context 'and the bottom half of the logo is wrong' do
            let(:image) { RomImage.build(title: 'TETRIS', replaced_bytes: { 0x011C => 0x00 }) }

            it { expect(described_class.parse(image)).to have_attributes(title: 'TETRIS') }
          end

          context 'and the whole logo is right' do
            let(:image) { RomImage.build(title: 'TETRIS') }

            it { expect(described_class.parse(image)).to be_frozen.and have_attributes(title: 'TETRIS') }
          end
        end
      end
    end
  end

  # https://gbdev.io/pandocs/Power_Up_Sequence.html#compatibility-palettes
  describe '#title_checksum' do
    # The last byte is the CGB flag too, and counts all the same.
    it 'adds the 16 bytes of the title as they are, and keeps the low 8 bits' do
      image = RomImage.build(title: "AB\x00\xFF", cgb_flag: 0x80)

      expect(described_class.parse(image).title_checksum).to eq((0x41 + 0x42 + 0xFF + 0x80) % 256)
    end
  end

  # https://gbdev.io/pandocs/The_Cartridge_Header.html#014b--old-licensee-code
  describe '#by_nintendo?' do
    context 'when the old licensee is another' do
      let(:image) { RomImage.build(replaced_bytes: { 0x014B => 0x08, 0x0144 => 0x30, 0x0145 => 0x31 }) }

      it('is false, whatever the new one is') { expect(described_class.parse(image)).not_to be_by_nintendo }
    end

    context 'when the old licensee is Nintendo' do
      let(:image) { RomImage.build(replaced_bytes: { 0x014B => 0x01 }) }

      it { expect(described_class.parse(image)).to be_by_nintendo }
    end

    context 'when the old licensee says to look at the new one' do
      context 'and that is another' do
        let(:image) { RomImage.build(replaced_bytes: { 0x014B => 0x33, 0x0144 => 0x30, 0x0145 => 0x38 }) }

        it { expect(described_class.parse(image)).not_to be_by_nintendo }
      end

      context 'and that is Nintendo' do
        let(:image) { RomImage.build(replaced_bytes: { 0x014B => 0x33, 0x0144 => 0x30, 0x0145 => 0x31 }) }

        it { expect(described_class.parse(image)).to be_by_nintendo }
      end
    end
  end

  describe '#title' do
    context 'when the header has no title' do
      it { expect(described_class.parse(RomImage.build(title: '')).title).to eq('') }
    end

    context 'when a zero ends the title' do
      let(:image) { RomImage.build(title: "PM_CRYSTAL\x00BYTE") }

      it 'leaves out what comes after the zero' do
        expect(described_class.parse(image).title).to eq('PM_CRYSTAL')
      end
    end

    context 'when the title fills its space' do
      context 'and the cartridge supports the Color' do
        let(:image) { RomImage.build(title: 'POKEMON_GLDAAUE', cgb_flag: 0x80) }

        it 'has 15 characters, without the CGB flag' do
          expect(described_class.parse(image).title).to eq('POKEMON_GLDAAUE')
        end
      end

      context 'and the cartridge does not support the Color' do
        let(:image) { RomImage.build(title: 'SIXTEEN LETTERS!') }

        it 'has 16 characters' do
          expect(described_class.parse(image).title).to eq('SIXTEEN LETTERS!')
        end
      end
    end

    context 'when some bytes are not printable ASCII' do
      let(:image) { RomImage.build(title: "\x1F ~\x7F\xE9") }

      it 'shows a question mark for each of them, in UTF-8', :aggregate_failures do
        title = described_class.parse(image).title

        expect(title).to eq('? ~??')
        expect(title.encoding).to eq(Encoding::UTF_8)
      end
    end
  end

  describe '#cgb_support' do
    context 'when bit 7 of $0143 is clear' do
      context 'and bit 6 is clear' do
        it { expect(described_class.parse(RomImage.build(cgb_flag: 0x00)).cgb_support).to eq(:none) }
      end

      context 'and bit 6 is set, as in a letter of an old title' do
        it { expect(described_class.parse(RomImage.build(cgb_flag: 0x53)).cgb_support).to eq(:none) }
      end
    end

    context 'when bit 7 of $0143 is set' do
      context 'and bit 6 is clear' do
        it { expect(described_class.parse(RomImage.build(cgb_flag: 0x80)).cgb_support).to eq(:optional) }
      end

      context 'and bit 6 is set' do
        it { expect(described_class.parse(RomImage.build(cgb_flag: 0xC0)).cgb_support).to eq(:required) }
      end
    end
  end

  describe '#type' do
    let(:image) { RomImage.build(type: 0x13) }

    it { expect(described_class.parse(image).type).to eq(Ruby::Gbc::Cartridge::Type.from_code(0x13)) }
  end

  describe '#rom_size' do
    context 'when the code is $00, 32 KiB' do
      it { expect(described_class.parse(RomImage.build(rom_size: 0x00)).rom_size).to eq(32_768) }
    end

    context 'when the code is $01, 64 KiB' do
      it { expect(described_class.parse(RomImage.build(rom_size: 0x01)).rom_size).to eq(65_536) }
    end

    context 'when the code is $02, 128 KiB' do
      it { expect(described_class.parse(RomImage.build(rom_size: 0x02)).rom_size).to eq(131_072) }
    end

    context 'when the code is $03, 256 KiB' do
      it { expect(described_class.parse(RomImage.build(rom_size: 0x03)).rom_size).to eq(262_144) }
    end

    context 'when the code is $04, 512 KiB' do
      it { expect(described_class.parse(RomImage.build(rom_size: 0x04)).rom_size).to eq(524_288) }
    end

    context 'when the code is $05, 1 MiB' do
      it { expect(described_class.parse(RomImage.build(rom_size: 0x05)).rom_size).to eq(1_048_576) }
    end

    context 'when the code is $06, 2 MiB' do
      it { expect(described_class.parse(RomImage.build(rom_size: 0x06)).rom_size).to eq(2_097_152) }
    end

    context 'when the code is $07, 4 MiB' do
      it { expect(described_class.parse(RomImage.build(rom_size: 0x07)).rom_size).to eq(4_194_304) }
    end

    context 'when the code is $08, 8 MiB' do
      it { expect(described_class.parse(RomImage.build(rom_size: 0x08)).rom_size).to eq(8_388_608) }
    end
  end

  # Pan Docs calls $01 unused; the 2 KiB are decision 5 of plans/01-cartridge-and-header.md.
  describe '#ram_size' do
    context 'when the code is $00, no RAM' do
      it { expect(described_class.parse(RomImage.build(ram_size: 0x00)).ram_size).to eq(0) }
    end

    context 'when the code is $01, 2 KiB by the unofficial documents' do
      it { expect(described_class.parse(RomImage.build(ram_size: 0x01)).ram_size).to eq(2_048) }
    end

    context 'when the code is $02, 8 KiB' do
      it { expect(described_class.parse(RomImage.build(ram_size: 0x02)).ram_size).to eq(8_192) }
    end

    context 'when the code is $03, 32 KiB' do
      it { expect(described_class.parse(RomImage.build(ram_size: 0x03)).ram_size).to eq(32_768) }
    end

    context 'when the code is $04, 128 KiB' do
      it { expect(described_class.parse(RomImage.build(ram_size: 0x04)).ram_size).to eq(131_072) }
    end

    context 'when the code is $05, 64 KiB' do
      it { expect(described_class.parse(RomImage.build(ram_size: 0x05)).ram_size).to eq(65_536) }
    end
  end

  # https://gbdev.io/pandocs/The_Cartridge_Header.html#014d--header-checksum
  describe '#checksum' do
    let(:image) { RomImage.build(replaced_bytes: { 0x014D => 0x5A }) }

    it('is the one in the ROM, right or wrong') { expect(described_class.parse(image).checksum).to eq(0x5A) }
  end

  # https://gbdev.io/pandocs/The_Cartridge_Header.html#014d--header-checksum
  describe '#checksum_valid?' do
    context 'when the stored checksum is not that of the header' do
      # A header of zeros, $19 bytes from $0134 to $014C: 0 - $19 is $E7.
      let(:image) { RomImage.build(replaced_bytes: { 0x014D => 0xE8 }) }

      it { expect(described_class.parse(image)).not_to be_checksum_valid }
    end

    context 'when the first byte it covers changed' do
      let(:image) { RomImage.build(title: 'TETRIS', replaced_bytes: { 0x0134 => 0x55 }) }

      it { expect(described_class.parse(image)).not_to be_checksum_valid }
    end

    context 'when the last byte it covers changed' do
      let(:image) { RomImage.build(replaced_bytes: { 0x014C => 0x01 }) }

      it { expect(described_class.parse(image)).not_to be_checksum_valid }
    end

    context 'when only bytes around the ones it covers changed' do
      let(:image) { RomImage.build(replaced_bytes: { 0x0133 => 0x01, 0x014E => 0x01 }) }

      it { expect(described_class.parse(image)).to be_checksum_valid }
    end

    context 'when the stored checksum is that of the header' do
      let(:image) { RomImage.build(replaced_bytes: { 0x014D => 0xE7 }) }

      it { expect(described_class.parse(image)).to be_checksum_valid }
    end
  end
end

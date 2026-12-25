# frozen_string_literal: true

# The rules are in https://gbdev.io/pandocs/Power_Up_Sequence.html#compatibility-palettes, and the tables in
# https://github.com/LIJI32/SameBoy/blob/master/BootROMs/cgb_boot.asm.
RSpec.describe Ruby::Gbc::Cgb::CompatibilityPalettes do
  # Nintendo is the licensee $01.
  describe '.for' do
    let(:header) { Ruby::Gbc::Cartridge::Header.parse(image) }

    context 'when the game is not of Nintendo' do
      let(:image) { RomImage.build(title: 'POKEMON RED') }

      it 'has those of any game, whatever the title' do
        expect(described_class.for(header)).to have_attributes(
          first_objects: [0x7FFF, 0x421F, 0x1CF2, 0x0000],
          second_objects: [0x7FFF, 0x421F, 0x1CF2, 0x0000],
          background: [0x7FFF, 0x1BEF, 0x6180, 0x0000]
        )
      end
    end

    context 'when the game is of Nintendo' do
      context 'but no title of the table has its sum' do
        let(:image) { RomImage.build(title: 'A', replaced_bytes: { 0x014B => 0x01 }) }

        it 'has those of any game' do
          expect(described_class.for(header).background).to eq([0x7FFF, 0x1BEF, 0x6180, 0x0000])
        end
      end

      # The sum is $14.
      context 'and its title is the only one with its sum' do
        let(:image) { RomImage.build(title: 'POKEMON RED', replaced_bytes: { 0x014B => 0x01 }) }

        it 'has those of that title' do
          expect(described_class.for(header)).to have_attributes(
            first_objects: [0x7FFF, 0x1BEF, 0x0200, 0x0000],
            second_objects: [0x7FFF, 0x421F, 0x1CF2, 0x0000],
            background: [0x7FFF, 0x421F, 0x1CF2, 0x0000]
          )
        end
      end

      # The sum is $61, which VEGAS STAKES has too.
      context 'and other titles have its sum' do
        context 'but no title with this sum has its fourth letter' do
          let(:image) { RomImage.build(title: 'a', replaced_bytes: { 0x014B => 0x01 }) }

          it 'has those of any game' do
            expect(described_class.for(header).background).to eq([0x7FFF, 0x1BEF, 0x6180, 0x0000])
          end
        end

        context 'and its fourth letter is the one of POKEMON BLUE' do
          let(:image) { RomImage.build(title: 'POKEMON BLUE', replaced_bytes: { 0x014B => 0x01 }) }

          it 'has those of that title' do
            expect(described_class.for(header).background).to eq([0x7FFF, 0x7E8C, 0x7C00, 0x0000])
          end
        end

        context 'and its fourth letter is the one of VEGAS STAKES' do
          let(:image) { RomImage.build(title: 'VEGAS STAKES', replaced_bytes: { 0x014B => 0x01 }) }

          it 'has those of that title' do
            expect(described_class.for(header).background).to eq([0x7FFF, 0x1BEF, 0x0200, 0x0000])
          end
        end
      end

      # The ROM takes the objects of this game from the middle of a row.
      context 'and its palettes are between two rows of the table' do
        let(:image) { RomImage.build(title: 'SUPER MARIOLAND', replaced_bytes: { 0x014B => 0x01 }) }

        it('has the end of one and the start of the other') do
          expect(described_class.for(header).first_objects).to eq([0x0000, 0x7FFF, 0x421F, 0x1CF2])
        end
      end
    end
  end

  describe '.named' do
    it 'has the palettes of those buttons' do
      expect(described_class.named('left')).to have_attributes(
        first_objects: [0x7FFF, 0x421F, 0x1CF2, 0x0000],
        second_objects: [0x7FFF, 0x1BEF, 0x0200, 0x0000],
        background: [0x7FFF, 0x7E8C, 0x7C00, 0x0000]
      )
    end

    it 'has the background of each of the 12 choices' do
      expect(described_class.names.to_h { |name| [name, described_class.named(name).background] }).to eq(
        'right' => [0x7FFF, 0x03EA, 0x011F, 0x0000],
        'right+a' => [0x7FFF, 0x1BEF, 0x6180, 0x0000],
        'right+b' => [0x0000, 0x4200, 0x037F, 0x7FFF],
        'left' => [0x7FFF, 0x7E8C, 0x7C00, 0x0000],
        'left+a' => [0x7FFF, 0x6E31, 0x454A, 0x0000],
        'left+b' => [0x7FFF, 0x5294, 0x294A, 0x0000],
        'up' => [0x7FFF, 0x32BF, 0x00D0, 0x0000],
        'up+a' => [0x7FFF, 0x421F, 0x1CF2, 0x0000],
        'up+b' => [0x639F, 0x4279, 0x15B0, 0x04CB],
        'down' => [0x53FF, 0x4A5F, 0x7E52, 0x0000],
        'down+a' => [0x7FFF, 0x03FF, 0x001F, 0x0000],
        'down+b' => [0x7FFF, 0x03FF, 0x012F, 0x0000]
      )
    end
  end
end

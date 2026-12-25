# frozen_string_literal: true

# The flag of the header: https://gbdev.io/pandocs/The_Cartridge_Header.html#0143--cgb-flag
RSpec.describe Ruby::Gbc::Models do
  describe '.choose' do
    context 'when nobody says a name' do
      context 'and the game does not know the Color' do
        let(:header) { Ruby::Gbc::Cartridge::Header.parse(RomImage.build(cgb_flag: 0x00)) }

        it('is the original') { expect(described_class.choose(header)).to be(Ruby::Gbc::Dmg) }
      end

      context 'and the game uses the Color if it finds one' do
        let(:header) { Ruby::Gbc::Cartridge::Header.parse(RomImage.build(cgb_flag: 0x80)) }

        it('is the Color') { expect(described_class.choose(header)).to be(Ruby::Gbc::Cgb) }
      end

      context 'and the game is only for the Color' do
        let(:header) { Ruby::Gbc::Cartridge::Header.parse(RomImage.build(cgb_flag: 0xC0)) }

        it('is the Color') { expect(described_class.choose(header)).to be(Ruby::Gbc::Cgb) }
      end
    end

    context 'when the name is that of the original' do
      let(:header) { Ruby::Gbc::Cartridge::Header.parse(RomImage.build(cgb_flag: 0xC0)) }

      it('is it, whatever the game wants') { expect(described_class.choose(header, 'dmg')).to be(Ruby::Gbc::Dmg) }
    end

    context 'when the name is that of the Color' do
      context 'and the game does not know it' do
        let(:header) { Ruby::Gbc::Cartridge::Header.parse(RomImage.build(cgb_flag: 0x00)) }

        it('is the Color as it plays the games of the original') do
          expect(described_class.choose(header, 'cgb')).to be(Ruby::Gbc::Cgb::NonCgbMode)
        end
      end

      context 'and the game knows it' do
        let(:header) { Ruby::Gbc::Cartridge::Header.parse(RomImage.build(cgb_flag: 0x80)) }

        it('is the Color') { expect(described_class.choose(header, 'cgb')).to be(Ruby::Gbc::Cgb) }
      end
    end
  end
end

# frozen_string_literal: true

require 'digest'
require 'json'

# The tables were compared, one by one, with https://github.com/LIJI32/SameBoy/blob/master/BootROMs/cgb_boot.asm by two
# scripts (plans/27-dmg-games-on-cgb.md, decision 3). This tells whether somebody changed them since.
RSpec.describe Ruby::Gbc::Cgb::CompatibilityPalettes::Tables do
  describe 'the data' do
    let(:tables) do
      [
        described_class::ROWS,
        described_class::SETS,
        described_class::BY_CHECKSUM,
        described_class::BY_CHECKSUM_AND_LETTER,
        described_class::BY_BUTTONS
      ]
    end

    it 'is what was compared' do
      expect(Digest::SHA256.hexdigest(JSON.generate(tables)))
        .to eq('5a6f1ad72ab873e250cb2b643fb701d50e8433f6547d98f782e3f66711d827aa')
    end
  end
end

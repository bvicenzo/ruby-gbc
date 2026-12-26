# frozen_string_literal: true

require 'tempfile'

RSpec.describe Ruby::Gbc::BootRom do
  # The sizes: https://gbdev.io/pandocs/Power_Up_Sequence.html
  describe '.from_file' do
    let(:file) { Tempfile.create('boot').tap { |created| created.binmode.write(image) }.tap(&:close) }

    after { File.delete(file.path) }

    context 'when the file has another size' do
      let(:image) { "\x31".b * 2304 }

      it 'raises an error that names it, and says which size it should have' do
        expect { described_class.from_file(file.path, Ruby::Gbc::Dmg) }
          .to raise_error(
            described_class::InvalidImage,
            "#{file.path} is not a boot ROM of this console: it has 2304 bytes, and should have 256"
          )
      end
    end

    context 'when the file has the size of that of the DMG' do
      let(:image) { "\x31\xFE".b * 128 }

      it('has its bytes') { expect(described_class.from_file(file.path, Ruby::Gbc::Dmg)).to eq([0x31, 0xFE] * 128) }
    end

    context 'when the file has the size of that of the Color' do
      let(:image) { "\x31\xFE".b * 1152 }

      it 'has its bytes, whatever the game is', :aggregate_failures do
        expect(described_class.from_file(file.path, Ruby::Gbc::Cgb)).to eq([0x31, 0xFE] * 1152)
        expect(described_class.from_file(file.path, Ruby::Gbc::Cgb::NonCgbMode)).to eq([0x31, 0xFE] * 1152)
      end
    end
  end
end

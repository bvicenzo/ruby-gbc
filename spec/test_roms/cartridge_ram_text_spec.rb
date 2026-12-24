# frozen_string_literal: true

# The bytes at $A000: https://github.com/retrio/gb-test-roms/blob/master/dmg_sound/readme.txt
RSpec.describe TestRoms::CartridgeRamText do
  describe '#result' do
    subject(:report) { described_class.new(bus) }

    let(:bus) do
      cartridge = Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(type: 0x08))

      Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge))
    end

    context 'when the signature is not there' do
      it { expect(report.result).to be_nil }
    end

    context 'when the signature is there' do
      context 'and the test still runs' do
        before do
          bytes = [0x80, 0xDE, 0xB0, 0x61, *'halt bug'.bytes, 0]
          bytes.each_with_index { |byte, index| bus.write(0xA000 + index, byte) }
        end

        it { expect(report.result).to be_nil }
      end

      context 'and the test failed' do
        before do
          bytes = [0x03, 0xDE, 0xB0, 0x61, *'halt bug'.bytes, 0]
          bytes.each_with_index { |byte, index| bus.write(0xA000 + index, byte) }
        end

        it { expect(report.result).to eq(TestRoms::RomResult.new(outcome: :failed, details: 'halt bug')) }
      end

      context 'and the test passed' do
        before do
          bytes = [0x00, 0xDE, 0xB0, 0x61, *'halt bug'.bytes, 0]
          bytes.each_with_index { |byte, index| bus.write(0xA000 + index, byte) }
        end

        it { expect(report.result).to eq(TestRoms::RomResult.new(outcome: :passed, details: 'halt bug')) }
      end
    end
  end

  describe '#text' do
    subject(:report) { described_class.new(bus) }

    let(:bus) do
      cartridge = Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(type: 0x08))

      Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge))
    end

    context 'when the signature is not there' do
      before { bus.write(0xA004, 0x41) }

      it { expect(report.text).to eq('') }
    end

    context 'when the signature is there' do
      before do
        bytes = [0x80, 0xDE, 0xB0, 0x61, *'IE IF'.bytes, 0, 0x41]
        bytes.each_with_index { |byte, index| bus.write(0xA000 + index, byte) }
      end

      it('goes to the first zero') { expect(report.text).to eq('IE IF') }
    end
  end
end

# frozen_string_literal: true

# The README of GBMicrotest: https://github.com/aappleby/GBMicrotest#readme
RSpec.describe TestRoms::HighRamValue do
  describe '#result' do
    subject(:value) { described_class.new(console, title:) }

    let(:console) { Ruby::Gbc::Console.new(cartridge: Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build)) }

    # Other suites keep their own data in the same addresses.
    context 'when the cartridge is not of GBMicrotest' do
      let(:title) { 'mooneye-gb' }

      before { console.bus.write(0xFF82, 0x01) }

      it { expect(value.result).to be_nil }
    end

    context 'when the cartridge is of GBMicrotest' do
      let(:title) { 'microtest' }

      context 'but the ROM has not ended' do
        it { expect(value.result).to be_nil }
      end

      context 'and the ROM failed' do
        before do
          console.bus.write(0xFF80, 0x12)
          console.bus.write(0xFF81, 0x0F)
          console.bus.write(0xFF82, 0xFF)
        end

        it 'gives the value that it got and the one that it wanted' do
          expect(value.result)
            .to eq(TestRoms::RomResult.new(outcome: :failed, details: 'the ROM got $12 and wanted $0F'))
        end
      end

      context 'and the ROM passed' do
        before do
          console.bus.write(0xFF80, 0x12)
          console.bus.write(0xFF81, 0x12)
          console.bus.write(0xFF82, 0x01)
        end

        it { expect(value.result).to be_passed }
      end
    end
  end
end

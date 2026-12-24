# frozen_string_literal: true

# https://github.com/Gekkio/mooneye-test-suite, "Pass/fail reporting". The programs load B, C, D, E, H and L, and end with
# LD B, B. The older version of the suite ends with the undefined opcode $ED instead:
# https://github.com/wilbertpol/mooneye-gb
RSpec.describe TestRoms::RegisterValues do
  describe '#result' do
    subject(:report) { described_class.new(console) }

    let(:console) { Ruby::Gbc::Console.new(cartridge: Ruby::Gbc::Cartridge::Loader.from_bytes(image)) }

    context 'when the registers have the values of a success' do
      let(:image) do
        RomImage.with_program([[0x06, 3], [0x0E, 5], [0x16, 8], [0x1E, 13], [0x26, 21], [0x2E, 34], [0x40]], length: 7)
      end

      # The first step is the jump over the header.
      context 'but the next instruction is not LD B, B' do
        before { 6.times { console.step } }

        it { expect(report.result).to be_nil }
      end

      context 'and the next instruction is LD B, B' do
        before { 7.times { console.step } }

        it { expect(report.result).to be_passed }
      end
    end

    context 'when the registers have the values of a success at the undefined opcode $ED' do
      let(:image) do
        RomImage.with_program([[0x06, 3], [0x0E, 5], [0x16, 8], [0x1E, 13], [0x26, 21], [0x2E, 34], [0xED]], length: 7)
      end

      before { 7.times { console.step } }

      it { expect(report.result).to be_passed }
    end

    context 'when the registers have the values of a failure at LD B, B' do
      let(:image) do
        RomImage.with_program(
          [[0x06, 0x42], [0x0E, 0x42], [0x16, 0x42], [0x1E, 0x42], [0x26, 0x42], [0x2E, 0x42], [0x40]],
          length: 7
        )
      end

      before { 7.times { console.step } }

      it { expect(report.result).to have_attributes(outcome: :failed) }
    end

    context 'when the registers have any other values at LD B, B' do
      let(:image) { RomImage.with_program([[0x40]], length: 1) }

      before { console.step }

      it { expect(report.result).to be_nil }
    end
  end
end

# frozen_string_literal: true

require 'stringio'

RSpec.describe TestRoms::SerialText do
  describe '#exchange' do
    context 'when nobody follows the text' do
      subject(:cable) { described_class.new }

      it 'keeps the character, and answers as a console with no cable', :aggregate_failures do
        expect(cable.exchange(0x41)).to eq(0xFF)
        expect(cable.exchange(0x42)).to eq(0xFF)
        expect(cable.text).to eq('AB')
      end
    end

    context 'when an output follows the text' do
      subject(:cable) { described_class.new(output:) }

      let(:output) { StringIO.new }

      it 'sends each character to it' do
        cable.exchange(0x41)

        expect(output.string).to eq('A')
      end
    end
  end

  describe '#result' do
    subject(:cable) { described_class.new }

    before { text.each_byte { |byte| cable.exchange(byte) } }

    context 'when the text has no verdict yet' do
      let(:text) { "06-ld r,r\n\n" }

      it { expect(cable.result).to be_nil }
    end

    context 'when the line of the verdict did not end yet' do
      let(:text) { "02-interrupts\n\nFailed" }

      it { expect(cable.result).to be_nil }
    end

    context 'when a line starts with "Failed"' do
      let(:text) { "02-interrupts\n\nFailed #4\n" }

      it { expect(cable.result).to eq(TestRoms::RomResult.new(outcome: :failed, details: text)) }
    end

    context 'when a line starts with "Passed"' do
      let(:text) { "06-ld r,r\n\nPassed\n" }

      it { expect(cable.result).to eq(TestRoms::RomResult.new(outcome: :passed, details: text)) }
    end
  end
end

# frozen_string_literal: true

RSpec.describe Ruby::Gbc::Bits do
  describe '.wrap_to_byte' do
    context 'when the value is below zero' do
      it { expect(described_class.wrap_to_byte(-1)).to eq(0xFF) }
    end

    context 'when the value is the largest that fits in a byte' do
      it { expect(described_class.wrap_to_byte(0xFF)).to eq(0xFF) }
    end

    context 'when the value is the first that does not fit in a byte' do
      it { expect(described_class.wrap_to_byte(0x100)).to eq(0x00) }
    end
  end

  describe '.wrap_to_word' do
    context 'when the value is below zero' do
      it { expect(described_class.wrap_to_word(-1)).to eq(0xFFFF) }
    end

    context 'when the value is the largest that fits in a word' do
      it { expect(described_class.wrap_to_word(0xFFFF)).to eq(0xFFFF) }
    end

    context 'when the value is the first that does not fit in a word' do
      it { expect(described_class.wrap_to_word(0x10000)).to eq(0x0000) }
    end
  end
end

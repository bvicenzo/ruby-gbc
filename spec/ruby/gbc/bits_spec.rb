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

  describe '.bit_field' do
    context 'when there are bits on at both sides of the field' do
      it { expect(described_class.bit_field(0b1_0110_1, position: 1, width: 4)).to eq(0b0110) }
    end

    context 'when the field starts at the lowest bit' do
      it { expect(described_class.bit_field(0b1010_0101, position: 0, width: 4)).to eq(0b0101) }
    end
  end

  describe '.combine_nibbles' do
    it('puts each in its half') { expect(described_class.combine_nibbles(low: 0xB, high: 0xA)).to eq(0xAB) }
  end

  describe '.keep_bits' do
    it('takes the others off') { expect(described_class.keep_bits(0b1011_0110, 0b1100_0011)).to eq(0b1000_0010) }
  end

  describe '.replace_bits' do
    it 'changes those of the mask, and no other' do
      expect(described_class.replace_bits(0b1011_0110, 0b1111_0000, 0b0100_0000)).to eq(0b0100_0110)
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

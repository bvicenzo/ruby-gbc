# frozen_string_literal: true

# https://gbdev.io/pandocs/Memory_Map.html#io-registers
RSpec.describe Ruby::Gbc::Bus::Unmapped do
  describe '#read' do
    subject(:unmapped) { described_class.new }

    it { expect(unmapped.read(0xFF03)).to eq(0xFF) }
  end

  describe '#write' do
    subject(:unmapped) { described_class.new }

    it 'keeps nothing' do
      unmapped.write(0xFF03, 0x12)

      expect(unmapped.read(0xFF03)).to eq(0xFF)
    end
  end
end

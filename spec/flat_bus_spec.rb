# frozen_string_literal: true

# The kinds of cycle are those of the sm83 cases: https://github.com/SingleStepTests/sm83
RSpec.describe FlatBus do
  describe '#read' do
    context 'when the byte at the address was given' do
      subject(:bus) { described_class.new(0xC000 => 0x42) }

      it 'returns it, and notes a cycle of reading', :aggregate_failures do
        expect(bus.read(0xC000)).to eq(0x42)
        expect(bus.cycles).to eq([[0xC000, 0x42, 'r-m']])
      end
    end

    context 'when the byte at the address was not given' do
      subject(:bus) { described_class.new(0xC000 => 0x42) }

      it 'returns zero, and notes a cycle of reading', :aggregate_failures do
        expect(bus.read(0xC001)).to eq(0x00)
        expect(bus.cycles).to eq([[0xC001, 0x00, 'r-m']])
      end
    end
  end

  describe '#write' do
    subject(:bus) { described_class.new(0xC000 => 0x42) }

    it 'replaces the byte, and notes a cycle of writing', :aggregate_failures do
      bus.write(0xC000, 0x12)

      expect(bus.bytes).to eq(0xC000 => 0x12)
      expect(bus.cycles).to eq([[0xC000, 0x12, '-wm']])
    end
  end

  describe '#idle' do
    subject(:bus) { described_class.new({}) }

    it 'notes a cycle with no address and no value' do
      bus.idle

      expect(bus.cycles).to eq([[nil, nil, '---']])
    end
  end

  describe '#cycles' do
    subject(:bus) { described_class.new(0xC000 => 0x42) }

    context 'when no cycle has passed' do
      it { expect(bus.cycles).to eq([]) }
    end

    context 'when several cycles have passed' do
      it 'has them in the order they happened' do
        bus.write(0xC001, 0x12)
        bus.idle
        bus.read(0xC000)

        expect(bus.cycles).to eq([[0xC001, 0x12, '-wm'], [nil, nil, '---'], [0xC000, 0x42, 'r-m']])
      end
    end
  end
end

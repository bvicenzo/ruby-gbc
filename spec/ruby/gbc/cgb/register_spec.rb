# frozen_string_literal: true

# The bits with no use read 1 (https://gbdev.io/pandocs/Memory_Map.html#io-registers).
RSpec.describe Ruby::Gbc::Cgb::Register do
  describe '#read' do
    context 'when nothing was written' do
      subject(:register) { described_class.new(writable: 0b0000_0111) }

      it('has 1 in the bits with no use') { expect(register.read(0xFF70)).to eq(0b1111_1000) }
    end

    context 'when somebody says what the boot ROM leaves' do
      subject(:register) { described_class.new(writable: 0b0000_0111, value: 0b0000_0101) }

      it('has that in the others') { expect(register.read(0xFF70)).to eq(0b1111_1101) }
    end

    context 'when somebody says which bits have no use' do
      subject(:register) { described_class.new(writable: 0b0000_0001, unused: 0b0111_1110) }

      it('has 1 only in them') { expect(register.read(0xFF4D)).to eq(0b0111_1110) }
    end
  end

  describe '#write' do
    context 'when nobody wants to know' do
      subject(:register) { described_class.new(writable: 0b0111_0000) }

      it 'changes only the bits that a program can change', :aggregate_failures do
        expect { register.write(0xFF75, 0b0101_0101) }.to change { register.read(0xFF75) }.to(0b1101_1111)
        expect { register.write(0xFF75, 0b1010_1010) }.to change { register.read(0xFF75) }.to(0b1010_1111)
      end
    end

    context 'when somebody wants to know' do
      subject(:register) { described_class.new(writable: 0b0000_0111) { |value| listener.select_bank(value) } }

      let(:listener) { instance_double(Ruby::Gbc::Ppu::VideoMemory, select_bank: nil) }

      it 'tells the new value, with only those bits' do
        register.write(0xFF70, 0b1111_1101)

        expect(listener).to have_received(:select_bank).with(0b0000_0101)
      end
    end
  end
end

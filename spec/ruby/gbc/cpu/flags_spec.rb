# frozen_string_literal: true

# Where each flag is in F: https://gbdev.io/pandocs/CPU_Registers_and_Flags.html
RSpec.describe Ruby::Gbc::Cpu::Flags do
  describe '#to_byte' do
    subject(:flags) { described_class.new }

    context 'when no flag was turned on' do
      it { expect(flags.to_byte).to eq(0x00) }
    end

    context 'when only the zero flag was turned on' do
      it 'sets bit 7 alone' do
        flags.zero = true

        expect(flags.to_byte).to eq(0x80)
      end
    end

    context 'when only the subtraction flag was turned on' do
      it 'sets bit 6 alone' do
        flags.subtraction = true

        expect(flags.to_byte).to eq(0x40)
      end
    end

    context 'when only the half-carry flag was turned on' do
      it 'sets bit 5 alone' do
        flags.half_carry = true

        expect(flags.to_byte).to eq(0x20)
      end
    end

    context 'when only the carry flag was turned on' do
      it 'sets bit 4 alone' do
        flags.carry = true

        expect(flags.to_byte).to eq(0x10)
      end
    end

    context 'when every flag was turned on' do
      it 'leaves the low 4 bits at 0' do
        flags.zero = true
        flags.subtraction = true
        flags.half_carry = true
        flags.carry = true

        expect(flags.to_byte).to eq(0xF0)
      end
    end
  end

  describe '#restore' do
    context 'when every bit is 0, and every flag was on' do
      subject(:flags) { described_class.new(0xF0) }

      it 'turns all of them off' do
        flags.restore(0x00)

        expect(flags).to have_attributes(zero?: false, subtraction?: false, half_carry?: false, carry?: false)
      end
    end

    context 'when only bit 7 is 1' do
      subject(:flags) { described_class.new }

      it 'turns on the zero flag alone' do
        flags.restore(0x80)

        expect(flags).to have_attributes(zero?: true, subtraction?: false, half_carry?: false, carry?: false)
      end
    end

    context 'when only bit 6 is 1' do
      subject(:flags) { described_class.new }

      it 'turns on the subtraction flag alone' do
        flags.restore(0x40)

        expect(flags).to have_attributes(zero?: false, subtraction?: true, half_carry?: false, carry?: false)
      end
    end

    context 'when only bit 5 is 1' do
      subject(:flags) { described_class.new }

      it 'turns on the half-carry flag alone' do
        flags.restore(0x20)

        expect(flags).to have_attributes(zero?: false, subtraction?: false, half_carry?: true, carry?: false)
      end
    end

    context 'when only bit 4 is 1' do
      subject(:flags) { described_class.new }

      it 'turns on the carry flag alone' do
        flags.restore(0x10)

        expect(flags).to have_attributes(zero?: false, subtraction?: false, half_carry?: false, carry?: true)
      end
    end

    context 'when only the low 4 bits are 1' do
      subject(:flags) { described_class.new }

      it 'keeps none of them', :aggregate_failures do
        flags.restore(0x0F)

        expect(flags).to have_attributes(zero?: false, subtraction?: false, half_carry?: false, carry?: false)
        expect(flags.to_byte).to eq(0x00)
      end
    end

    context 'when every bit is 1' do
      subject(:flags) { described_class.new }

      it 'turns on the four flags, and drops the low 4 bits', :aggregate_failures do
        flags.restore(0xFF)

        expect(flags).to have_attributes(zero?: true, subtraction?: true, half_carry?: true, carry?: true)
        expect(flags.to_byte).to eq(0xF0)
      end
    end
  end
end

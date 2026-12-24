# frozen_string_literal: true

RSpec.describe Ruby::Gbc::Cpu::Registers do
  describe '.new' do
    context 'when no register is given' do
      it 'sets all of them to zero' do
        expect(described_class.new).to have_attributes(
          accumulator: 0,
          flags: 0,
          register_b: 0,
          register_c: 0,
          register_d: 0,
          register_e: 0,
          register_h: 0,
          register_l: 0,
          stack_pointer: 0,
          program_counter: 0
        )
      end
    end

    context 'when some registers are given' do
      it 'sets the others to zero' do
        expect(described_class.new(accumulator: 0x12, program_counter: 0xC000))
          .to have_attributes(accumulator: 0x12, program_counter: 0xC000, flags: 0, register_b: 0, stack_pointer: 0)
      end
    end
  end
end

# frozen_string_literal: true

# The format of the cases: https://github.com/SingleStepTests/sm83
RSpec.describe Sm83Cases do
  describe '.load' do
    subject(:sm83_cases) { described_class }

    let(:file) { Sm83CaseData.write_cases(21) }

    after { File.delete(file.path) }

    it('gives all the cases of the file') { expect(sm83_cases.load(file.path).map(&:name)).to eq([*0..20]) }
  end

  describe '.sample' do
    subject(:sm83_cases) { described_class }

    let(:file) { Sm83CaseData.write_cases(21) }

    after { File.delete(file.path) }

    it('gives the first 20 cases of the file') { expect(sm83_cases.sample(file.path).map(&:name)).to eq([*0..19]) }
  end

  describe '#agree_with_the_cpu' do
    context 'when there is no case' do
      subject(:no_cases) { [] }

      it('does not match, because nothing was judged') { expect(no_cases).not_to agree_with_the_cpu }
    end

    context 'when one of the cases differs from the CPU' do
      let(:agreeing_case) { instance_double(described_class::Case, difference: nil) }
      let(:differing_case) { instance_double(described_class::Case, difference: 'a difference') }

      it('does not match') { expect([agreeing_case, differing_case]).not_to agree_with_the_cpu }
    end

    context 'when no case differs from the CPU' do
      let(:agreeing_case) { instance_double(described_class::Case, difference: nil) }

      it('matches') { expect([agreeing_case]).to agree_with_the_cpu }
    end
  end

  describe Sm83Cases::Matcher do
    describe '#failure_message' do
      subject(:matcher) { described_class.new }

      context 'when there is no case' do
        before { matcher.matches?([]) }

        it { expect(matcher.failure_message).to eq('expected at least one case') }
      end

      context 'when several cases differ from the CPU' do
        let(:first_case) { instance_double(Sm83Cases::Case, difference: 'the first difference') }
        let(:second_case) { instance_double(Sm83Cases::Case, difference: 'the second difference') }

        before { matcher.matches?([first_case, second_case]) }

        it('shows only the first difference') { expect(matcher.failure_message).to eq('the first difference') }
      end
    end

    describe '#failure_message_when_negated' do
      subject(:matcher) { described_class.new }

      it 'says that every case agrees' do
        expect(matcher.failure_message_when_negated)
          .to eq('expected some case to differ from the CPU, but every one agrees')
      end
    end

    describe '#description' do
      subject(:matcher) { described_class.new }

      it { expect(matcher.description).to eq('agree with the CPU') }
    end
  end

  # The instruction is NOP, $00, which reads its opcode and does nothing else, unless the context says another one.
  describe Sm83Cases::Case do
    describe '#difference' do
      subject(:sm83_case) { described_class.new({ name: '00 0000', initial:, final:, cycles: }) }

      context 'when the CPU ends with another value in a register' do
        let(:initial) { Sm83CaseData.state(pc: 0xC000, b: 0x02, ram: [[0xC000, 0x00]]) }
        let(:final) { Sm83CaseData.state(pc: 0xC001, b: 0x12, ram: [[0xC000, 0x00]]) }
        let(:cycles) { [[0xC000, 0x00, 'r-m']] }

        it 'names the register' do
          expect(sm83_case.difference).to eq('00 0000: register_b is $2, but the case has $12')
        end
      end

      context 'when the CPU ends with the interrupts enabled, and the case does not' do
        let(:initial) { Sm83CaseData.state(pc: 0xC000, ime: 1, ram: [[0xC000, 0x00]]) }
        let(:final) { Sm83CaseData.state(pc: 0xC001, ime: 0, ram: [[0xC000, 0x00]]) }
        let(:cycles) { [[0xC000, 0x00, 'r-m']] }

        it 'says so' do
          expect(sm83_case.difference).to eq('00 0000: interrupts_enabled is true, but the case has false')
        end
      end

      # Only the cases of EI have `ei`.
      context 'when the case ends about to enable the interrupts, and the CPU does not' do
        let(:initial) { Sm83CaseData.state(pc: 0xC000, ram: [[0xC000, 0x00]]) }
        let(:final) { Sm83CaseData.state(pc: 0xC001, ei: 1, ram: [[0xC000, 0x00]]) }
        let(:cycles) { [[0xC000, 0x00, 'r-m']] }

        it 'says so' do
          expect(sm83_case.difference).to eq('00 0000: enabling_interrupts is false, but the case has true')
        end
      end

      context 'when the CPU ends with another byte in memory' do
        let(:initial) { Sm83CaseData.state(pc: 0xC000, b: 0x02, ram: [[0xC000, 0x00]]) }
        let(:final) { Sm83CaseData.state(pc: 0xC001, b: 0x02, ram: [[0xC000, 0x00], [0xD000, 0x12]]) }
        let(:cycles) { [[0xC000, 0x00, 'r-m']] }

        it 'names the address' do
          expect(sm83_case.difference).to eq('00 0000: the byte at $D000 is $0, but the case has $12')
        end
      end

      context 'when the CPU takes other cycles' do
        let(:initial) { Sm83CaseData.state(pc: 0xC000, b: 0x02, ram: [[0xC000, 0x00]]) }
        let(:final) { Sm83CaseData.state(pc: 0xC001, b: 0x02, ram: [[0xC000, 0x00]]) }
        let(:cycles) { [[0xC000, 0x00, 'r-m'], [0xC000, 0x00, '---'], [0xD000, 0x12, '-wm']] }

        it 'shows the cycles of both, with no address in those that have no access' do
          expect(sm83_case.difference)
            .to eq('00 0000: the cycles are [$C000 $0 r-m], but the case has [$C000 $0 r-m, ---, $D000 $12 -wm]')
        end
      end

      context 'when the instruction halts the CPU, and the case has no more cycles' do
        let(:initial) { Sm83CaseData.state(pc: 0xC000, ram: [[0xC000, 0x76]]) }
        let(:final) { Sm83CaseData.state(pc: 0xC001, ram: [[0xC000, 0x76]]) }
        let(:cycles) { [[0xC000, 0x76, 'r-m']] }

        it 'says so, because nothing else would show it' do
          expect(sm83_case.difference).to eq('00 0000: the CPU is at rest, but the case has no cycles of rest')
        end
      end

      # The cases of HALT, $76, go on for some cycles after the instruction, which takes one.
      context 'when the instruction halts the CPU, and the case has more cycles' do
        let(:initial) { Sm83CaseData.state(pc: 0xC000, ram: [[0xC000, 0x76]]) }
        let(:final) { Sm83CaseData.state(pc: 0xC001, ram: [[0xC000, 0x76]]) }
        let(:cycles) { [[0xC000, 0x76, 'r-m'], [0xC000, 0x76, '---'], [0xC000, 0x76, '---']] }

        it('lets the CPU rest for the others') { expect(sm83_case.difference).to be_nil }
      end

      context 'when the CPU does what the case has' do
        let(:initial) { Sm83CaseData.state(pc: 0xC000, b: 0x02, ime: 1, ram: [[0xC000, 0x00]]) }
        let(:final) { Sm83CaseData.state(pc: 0xC001, b: 0x02, ime: 1, ram: [[0xC000, 0x00]]) }
        let(:cycles) { [[0xC000, 0x00, 'r-m']] }

        it { expect(sm83_case.difference).to be_nil }
      end
    end
  end
end

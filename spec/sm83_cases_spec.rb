# frozen_string_literal: true

require 'json'
require 'tempfile'

# The format of the cases: https://github.com/SingleStepTests/sm83
RSpec.describe Sm83Cases do
  describe '.load' do
    subject(:sm83_cases) { described_class }

    let(:file) do
      Tempfile.create('00.json').tap do |json_file|
        json_file.write(JSON.generate(Array.new(21) { |number| { name: number } }))
        json_file.close
      end
    end

    after { File.delete(file.path) }

    it('gives all the cases of the file') { expect(sm83_cases.load(file.path).map(&:name)).to eq([*0..20]) }
  end

  describe '.sample' do
    subject(:sm83_cases) { described_class }

    let(:file) do
      Tempfile.create('00.json').tap do |json_file|
        json_file.write(JSON.generate(Array.new(21) { |number| { name: number } }))
        json_file.close
      end
    end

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

    describe '#description' do
      subject(:matcher) { described_class.new }

      it { expect(matcher.description).to eq('agree with the CPU') }
    end
  end

  # The instruction is always NOP, $00, which reads its opcode and does nothing else.
  describe Sm83Cases::Case do
    describe '#difference' do
      subject(:sm83_case) { described_class.new({ name: '00 0000', initial:, final:, cycles: }) }

      let(:initial) { Sm83State.build(pc: 0xC000, b: 0x02, ram: [[0xC000, 0x00]]) }

      context 'when the CPU ends with another value in a register' do
        let(:final) { Sm83State.build(pc: 0xC001, b: 0x12, ram: [[0xC000, 0x00]]) }
        let(:cycles) { [[0xC000, 0x00, 'r-m']] }

        it 'names the register' do
          expect(sm83_case.difference).to eq('00 0000: register_b is $2, but the case has $12')
        end
      end

      context 'when the CPU ends with another byte in memory' do
        let(:final) { Sm83State.build(pc: 0xC001, b: 0x02, ram: [[0xC000, 0x00], [0xD000, 0x12]]) }
        let(:cycles) { [[0xC000, 0x00, 'r-m']] }

        it 'names the address' do
          expect(sm83_case.difference).to eq('00 0000: the byte at $D000 is $0, but the case has $12')
        end
      end

      context 'when the CPU takes other cycles' do
        let(:final) { Sm83State.build(pc: 0xC001, b: 0x02, ram: [[0xC000, 0x00]]) }
        let(:cycles) { [[0xC000, 0x00, 'r-m'], [0xC000, 0x00, '---'], [0xD000, 0x12, '-wm']] }

        it 'shows the cycles of both, with no address in those that have no access' do
          expect(sm83_case.difference)
            .to eq('00 0000: the cycles are [$C000 $0 r-m], but the case has [$C000 $0 r-m, ---, $D000 $12 -wm]')
        end
      end

      context 'when the CPU does what the case has' do
        let(:final) { Sm83State.build(pc: 0xC001, b: 0x02, ram: [[0xC000, 0x00]]) }
        let(:cycles) { [[0xC000, 0x00, 'r-m']] }

        it { expect(sm83_case.difference).to be_nil }
      end
    end
  end
end

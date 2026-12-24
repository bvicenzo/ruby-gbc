# frozen_string_literal: true

RSpec.describe Ruby::Gbc::Cpu do
  describe '#step' do
    # What each opcode is: https://gekkio.fi/files/gb-docs/gbctr.pdf, table A.1. What it does: the cases of
    # https://github.com/SingleStepTests/sm83.
    context 'when the opcode is $18, JR e', test_rom: 'sm83/18.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/18.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/18.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $20, JR NZ, e', test_rom: 'sm83/20.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/20.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/20.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $28, JR Z, e', test_rom: 'sm83/28.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/28.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/28.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $30, JR NC, e', test_rom: 'sm83/30.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/30.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/30.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $38, JR C, e', test_rom: 'sm83/38.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/38.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/38.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $C2, JP NZ, nn', test_rom: 'sm83/c2.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/c2.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/c2.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $C3, JP nn', test_rom: 'sm83/c3.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/c3.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/c3.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $CA, JP Z, nn', test_rom: 'sm83/ca.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/ca.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/ca.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $D2, JP NC, nn', test_rom: 'sm83/d2.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/d2.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/d2.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $DA, JP C, nn', test_rom: 'sm83/da.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/da.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/da.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $E9, JP HL', test_rom: 'sm83/e9.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/e9.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/e9.json'))).to agree_with_the_cpu }
    end

    # The offset counts from the instruction after JR: https://gekkio.fi/files/gb-docs/gbctr.pdf, 7.7.
    context 'when JR jumps' do
      subject(:cpu) { described_class.new(bus:, registers:) }

      context 'and the operand is $7F, the farthest ahead' do
        let(:bus) { FlatBus.new(0xC000 => 0x18, 0xC001 => 0x7F) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000) }

        it 'goes 127 bytes ahead of the next instruction' do
          cpu.step

          expect(cpu.registers).to have_attributes(program_counter: 0xC081)
        end
      end

      context 'and the operand is $80, the farthest back' do
        let(:bus) { FlatBus.new(0xC000 => 0x18, 0xC001 => 0x80) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000) }

        it 'goes 128 bytes back from the next instruction' do
          cpu.step

          expect(cpu.registers).to have_attributes(program_counter: 0xBF82)
        end
      end

      context 'and the target is past the last address' do
        let(:bus) { FlatBus.new(0xFFF0 => 0x18, 0xFFF1 => 0x10) }
        let(:registers) { described_class::Registers.new(program_counter: 0xFFF0) }

        it 'goes on from $0000' do
          cpu.step

          expect(cpu.registers).to have_attributes(program_counter: 0x0002)
        end
      end

      context 'and the target is before the first address' do
        let(:bus) { FlatBus.new(0x0000 => 0x18, 0x0001 => 0xFD) }
        let(:registers) { described_class::Registers.new(program_counter: 0x0000) }

        it 'goes back from $FFFF' do
          cpu.step

          expect(cpu.registers).to have_attributes(program_counter: 0xFFFF)
        end
      end
    end

    # The operand is read even when the condition is false: https://gekkio.fi/files/gb-docs/gbctr.pdf, 7.7.
    context 'when a conditional jump finds its condition false' do
      subject(:cpu) { described_class.new(bus:, registers: described_class::Registers.new(program_counter: 0xC000)) }

      context 'and it is JR Z' do
        let(:bus) { FlatBus.new(0xC000 => 0x28, 0xC001 => 0x10) }

        it 'reads the operand, and goes on at the next instruction', :aggregate_failures do
          cpu.step

          expect(cpu.registers).to have_attributes(program_counter: 0xC002)
          expect(bus.cycles).to eq([[0xC000, 0x28, 'r-m'], [0xC001, 0x10, 'r-m']])
        end
      end

      context 'and it is JP Z' do
        let(:bus) { FlatBus.new(0xC000 => 0xCA, 0xC001 => 0x34, 0xC002 => 0x12) }

        it 'reads the operand, and goes on at the next instruction', :aggregate_failures do
          cpu.step

          expect(cpu.registers).to have_attributes(program_counter: 0xC003)
          expect(bus.cycles).to eq([[0xC000, 0xCA, 'r-m'], [0xC001, 0x34, 'r-m'], [0xC002, 0x12, 'r-m']])
        end
      end
    end
  end
end

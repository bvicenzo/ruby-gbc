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

    context 'when the opcode is $76, HALT', test_rom: 'sm83/76.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/76.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/76.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $C0, RET NZ', test_rom: 'sm83/c0.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/c0.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/c0.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $C2, JP NZ, nn', test_rom: 'sm83/c2.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/c2.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/c2.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $C3, JP nn', test_rom: 'sm83/c3.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/c3.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/c3.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $C4, CALL NZ, nn', test_rom: 'sm83/c4.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/c4.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/c4.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $C7, RST $00', test_rom: 'sm83/c7.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/c7.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/c7.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $C8, RET Z', test_rom: 'sm83/c8.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/c8.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/c8.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $C9, RET', test_rom: 'sm83/c9.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/c9.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/c9.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $CA, JP Z, nn', test_rom: 'sm83/ca.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/ca.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/ca.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $CC, CALL Z, nn', test_rom: 'sm83/cc.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cc.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/cc.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $CD, CALL nn', test_rom: 'sm83/cd.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cd.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/cd.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $CF, RST $08', test_rom: 'sm83/cf.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cf.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/cf.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $D0, RET NC', test_rom: 'sm83/d0.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/d0.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/d0.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $D2, JP NC, nn', test_rom: 'sm83/d2.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/d2.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/d2.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $D4, CALL NC, nn', test_rom: 'sm83/d4.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/d4.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/d4.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $D7, RST $10', test_rom: 'sm83/d7.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/d7.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/d7.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $D8, RET C', test_rom: 'sm83/d8.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/d8.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/d8.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $D9, RETI', test_rom: 'sm83/d9.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/d9.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/d9.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $DA, JP C, nn', test_rom: 'sm83/da.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/da.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/da.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $DC, CALL C, nn', test_rom: 'sm83/dc.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/dc.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/dc.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $DF, RST $18', test_rom: 'sm83/df.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/df.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/df.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $E7, RST $20', test_rom: 'sm83/e7.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/e7.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/e7.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $E9, JP HL', test_rom: 'sm83/e9.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/e9.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/e9.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $EF, RST $28', test_rom: 'sm83/ef.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/ef.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/ef.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $F3, DI', test_rom: 'sm83/f3.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/f3.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/f3.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $F7, RST $30', test_rom: 'sm83/f7.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/f7.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/f7.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $FB, EI', test_rom: 'sm83/fb.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/fb.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/fb.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $FF, RST $38', test_rom: 'sm83/ff.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/ff.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/ff.json'))).to agree_with_the_cpu }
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

    # https://gekkio.fi/files/gb-docs/gbctr.pdf, 7.7.
    context 'when a conditional call finds its condition false' do
      subject(:cpu) { described_class.new(bus:, registers:) }

      let(:bus) { FlatBus.new(0xC000 => 0xCC, 0xC001 => 0x34, 0xC002 => 0x12) }
      let(:registers) { described_class::Registers.new(program_counter: 0xC000, stack_pointer: 0xFFFE) }

      it 'reads the operand, goes on at the next instruction, and leaves the stack alone', :aggregate_failures do
        cpu.step

        expect(cpu.registers).to have_attributes(program_counter: 0xC003, stack_pointer: 0xFFFE)
        expect(bus.cycles).to eq([[0xC000, 0xCC, 'r-m'], [0xC001, 0x34, 'r-m'], [0xC002, 0x12, 'r-m']])
      end
    end

    context 'when a conditional return finds its condition false' do
      subject(:cpu) { described_class.new(bus:, registers:) }

      let(:bus) { FlatBus.new(0xC000 => 0xC8, 0xD000 => 0x34, 0xD001 => 0x12) }
      let(:registers) { described_class::Registers.new(program_counter: 0xC000, stack_pointer: 0xD000) }

      it 'goes on at the next instruction after one more cycle, and leaves the stack alone', :aggregate_failures do
        cpu.step

        expect(cpu.registers).to have_attributes(program_counter: 0xC001, stack_pointer: 0xD000)
        expect(bus.cycles).to eq([[0xC000, 0xC8, 'r-m'], [nil, nil, '---']])
      end
    end

    context 'when a routine returns' do
      subject(:cpu) { described_class.new(bus:, registers:) }

      let(:registers) { described_class::Registers.new(program_counter: 0xC0FD, stack_pointer: 0xFFFE) }

      context 'and CALL called it' do
        let(:bus) { FlatBus.new(0xC0FD => 0xCD, 0xC0FE => 0x34, 0xC0FF => 0x12, 0x1234 => 0xC9) }

        it 'goes on after the call, with the stack pointer where it was' do
          2.times { cpu.step }

          expect(cpu.registers).to eq(registers.with(program_counter: 0xC100))
        end
      end

      context 'and RST called it' do
        let(:bus) { FlatBus.new(0xC0FD => 0xEF, 0x0028 => 0xC9) }

        it 'goes on after the call, with the stack pointer where it was' do
          2.times { cpu.step }

          expect(cpu.registers).to eq(registers.with(program_counter: 0xC0FE))
        end
      end
    end

    # https://gbdev.io/pandocs/Interrupts.html: the effect of EI is delayed by one instruction. DI has effect at once,
    # and also cancels an EI (https://gekkio.fi/files/gb-docs/gbctr.pdf, 7.8).
    context 'when EI runs with the interrupts disabled' do
      subject(:cpu) { described_class.new(bus:, interrupts_enabled: false) }

      context 'and nothing ran after it' do
        let(:bus) { FlatBus.new(0x0000 => 0xFB) }

        it 'is about to enable them, but they are still disabled', :aggregate_failures do
          cpu.step

          expect(cpu).to be_enabling_interrupts
          expect(cpu).not_to be_interrupts_enabled
        end
      end

      context 'and DI ran after it' do
        let(:bus) { FlatBus.new(0x0000 => 0xFB, 0x0001 => 0xF3) }

        it 'leaves them disabled for good', :aggregate_failures do
          2.times { cpu.step }

          expect(cpu).not_to be_interrupts_enabled
          expect { cpu.step }.not_to change(cpu, :interrupts_enabled?)
        end
      end

      context 'and another EI ran after it' do
        let(:bus) { FlatBus.new(0x0000 => 0xFB, 0x0001 => 0xFB) }

        it 'enables them, because the second one does not start the delay again' do
          2.times { cpu.step }

          expect(cpu).to be_interrupts_enabled
        end
      end

      context 'and any other instruction ran after it' do
        let(:bus) { FlatBus.new(0x0000 => 0xFB, 0x0001 => 0x00) }

        it 'enables them, and has nothing more to do', :aggregate_failures do
          2.times { cpu.step }

          expect(cpu).to be_interrupts_enabled
          expect(cpu).not_to be_enabling_interrupts
        end
      end
    end

    context 'when RETI runs with the interrupts disabled' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0xD9), interrupts_enabled: false) }

      it 'enables them at once' do
        cpu.step

        expect(cpu).to be_interrupts_enabled
      end
    end

    # Plan 06 wakes the CPU up: https://gbdev.io/pandocs/halt.html
    context 'when HALT has run' do
      subject(:cpu) { described_class.new(bus:) }

      let(:bus) { FlatBus.new(0x0000 => 0x76) }

      before { cpu.step }

      it 'runs nothing more, and lets one machine cycle pass at each step', :aggregate_failures do
        expect { 2.times { cpu.step } }.not_to change(cpu, :registers)
        expect(bus.cycles).to eq([[0x0000, 0x76, 'r-m'], [nil, nil, '---'], [nil, nil, '---']])
        expect(cpu).to be_halted
      end
    end

    # STOP has 2 bytes, and the second is ignored (https://gbdev.io/pandocs/Reducing_Power_Consumption.html). The sm83
    # cases of $10 say 1 byte, so they are not run (plans/05-cpu-control-flow.md, decision 1). The second byte here is
    # INC B, which would show if it ran.
    context 'when STOP has run' do
      subject(:cpu) { described_class.new(bus:) }

      let(:bus) { FlatBus.new(0x0000 => 0x10, 0x0001 => 0x04) }

      before { cpu.step }

      it 'has read its second byte, and ignored it', :aggregate_failures do
        expect(cpu.registers).to eq(described_class::Registers.new(program_counter: 0x0002))
        expect(bus.cycles).to eq([[0x0000, 0x10, 'r-m'], [0x0001, 0x04, 'r-m']])
      end

      it 'runs nothing more, and lets one machine cycle pass at each step', :aggregate_failures do
        expect { 2.times { cpu.step } }.not_to change(cpu, :registers)
        expect(bus.cycles.last(2)).to eq([[nil, nil, '---'], [nil, nil, '---']])
        expect(cpu).to be_stopped
      end
    end
  end
end

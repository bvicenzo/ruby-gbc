# frozen_string_literal: true

RSpec.describe Ruby::Gbc::Cpu do
  describe '#registers' do
    context 'when none was given' do
      subject(:cpu) { described_class.new(bus: FlatBus.new({})) }

      it('starts with all of them at zero') { expect(cpu.registers).to eq(described_class::Registers.new) }
    end

    # The low 4 bits of F do not exist: https://gbdev.io/pandocs/CPU_Registers_and_Flags.html
    context 'when they were given' do
      subject(:cpu) { described_class.new(bus: FlatBus.new({}), registers:) }

      let(:registers) do
        described_class::Registers.new(
          accumulator: 0x01,
          flags: 0xFF,
          register_b: 0x02,
          register_c: 0x03,
          register_d: 0x04,
          register_e: 0x05,
          register_h: 0x06,
          register_l: 0x07,
          stack_pointer: 0xFFFE,
          program_counter: 0x0100
        )
      end

      it('starts with them, but for the low 4 bits of F') { expect(cpu.registers).to eq(registers.with(flags: 0xF0)) }
    end
  end

  describe '#locked?' do
    subject(:cpu) { described_class.new(bus: FlatBus.new({})) }

    it('is false in a new CPU') { expect(cpu).not_to be_locked }
  end

  describe '#locking_opcode' do
    subject(:cpu) { described_class.new(bus: FlatBus.new({})) }

    it('is nil in a new CPU') { expect(cpu.locking_opcode).to be_nil }
  end

  describe '#step' do
    # The opcodes that lock the CPU up: https://gbdev.io/pandocs/CPU_Instruction_Set.html
    context 'when the opcode is $D3, which is undefined' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0xD3)) }

      it 'locks the CPU up, and tells the opcode', :aggregate_failures do
        cpu.step

        expect(cpu).to be_locked
        expect(cpu.locking_opcode).to eq(0xD3)
      end
    end

    context 'when the opcode is $DB, which is undefined' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0xDB)) }

      it 'locks the CPU up, and tells the opcode', :aggregate_failures do
        cpu.step

        expect(cpu).to be_locked
        expect(cpu.locking_opcode).to eq(0xDB)
      end
    end

    context 'when the opcode is $DD, which is undefined' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0xDD)) }

      it 'locks the CPU up, and tells the opcode', :aggregate_failures do
        cpu.step

        expect(cpu).to be_locked
        expect(cpu.locking_opcode).to eq(0xDD)
      end
    end

    context 'when the opcode is $E3, which is undefined' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0xE3)) }

      it 'locks the CPU up, and tells the opcode', :aggregate_failures do
        cpu.step

        expect(cpu).to be_locked
        expect(cpu.locking_opcode).to eq(0xE3)
      end
    end

    context 'when the opcode is $E4, which is undefined' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0xE4)) }

      it 'locks the CPU up, and tells the opcode', :aggregate_failures do
        cpu.step

        expect(cpu).to be_locked
        expect(cpu.locking_opcode).to eq(0xE4)
      end
    end

    context 'when the opcode is $EB, which is undefined' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0xEB)) }

      it 'locks the CPU up, and tells the opcode', :aggregate_failures do
        cpu.step

        expect(cpu).to be_locked
        expect(cpu.locking_opcode).to eq(0xEB)
      end
    end

    context 'when the opcode is $EC, which is undefined' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0xEC)) }

      it 'locks the CPU up, and tells the opcode', :aggregate_failures do
        cpu.step

        expect(cpu).to be_locked
        expect(cpu.locking_opcode).to eq(0xEC)
      end
    end

    context 'when the opcode is $ED, which is undefined' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0xED)) }

      it 'locks the CPU up, and tells the opcode', :aggregate_failures do
        cpu.step

        expect(cpu).to be_locked
        expect(cpu.locking_opcode).to eq(0xED)
      end
    end

    context 'when the opcode is $F4, which is undefined' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0xF4)) }

      it 'locks the CPU up, and tells the opcode', :aggregate_failures do
        cpu.step

        expect(cpu).to be_locked
        expect(cpu.locking_opcode).to eq(0xF4)
      end
    end

    context 'when the opcode is $FC, which is undefined' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0xFC)) }

      it 'locks the CPU up, and tells the opcode', :aggregate_failures do
        cpu.step

        expect(cpu).to be_locked
        expect(cpu.locking_opcode).to eq(0xFC)
      end
    end

    context 'when the opcode is $FD, which is undefined' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0xFD)) }

      it 'locks the CPU up, and tells the opcode', :aggregate_failures do
        cpu.step

        expect(cpu).to be_locked
        expect(cpu.locking_opcode).to eq(0xFD)
      end
    end

    context 'when an undefined opcode has locked the CPU up' do
      subject(:cpu) { described_class.new(bus:) }

      let(:bus) { FlatBus.new(0x0000 => 0xD3) }

      before { cpu.step }

      it 'runs nothing more, and lets one machine cycle pass at each step', :aggregate_failures do
        expect { 2.times { cpu.step } }.not_to change(cpu, :registers)
        expect(bus.cycles).to eq([[0x0000, 0xD3, 'r-m'], [nil, nil, '---'], [nil, nil, '---']])
        expect(cpu).to be_locked
      end
    end

    # One of each row of the opcode table that has any. Plans 04 and 05 implement them.
    context 'when the opcode is $03, INC BC, which is not implemented yet' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0x03)) }

      it 'refuses it, telling the opcode and its address' do
        expect { cpu.step }
          .to raise_error(described_class::UnimplementedOpcode, 'opcode $03 at $0000 is not implemented yet')
      end
    end

    context 'when the opcode is $10, STOP, which is not implemented yet' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0x10)) }

      it 'refuses it, telling the opcode and its address' do
        expect { cpu.step }
          .to raise_error(described_class::UnimplementedOpcode, 'opcode $10 at $0000 is not implemented yet')
      end
    end

    context 'when the opcode is $20, JR NZ, e, which is not implemented yet' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0x20)) }

      it 'refuses it, telling the opcode and its address' do
        expect { cpu.step }
          .to raise_error(described_class::UnimplementedOpcode, 'opcode $20 at $0000 is not implemented yet')
      end
    end

    context 'when the opcode is $34, INC (HL), which is not implemented yet' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0x34)) }

      it 'refuses it, telling the opcode and its address' do
        expect { cpu.step }
          .to raise_error(described_class::UnimplementedOpcode, 'opcode $34 at $0000 is not implemented yet')
      end
    end

    context 'when the opcode is $76, HALT, which is not implemented yet' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0x76)) }

      it 'refuses it, telling the opcode and its address' do
        expect { cpu.step }
          .to raise_error(described_class::UnimplementedOpcode, 'opcode $76 at $0000 is not implemented yet')
      end
    end

    context 'when the opcode is $80, ADD B, which is not implemented yet' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0x80)) }

      it 'refuses it, telling the opcode and its address' do
        expect { cpu.step }
          .to raise_error(described_class::UnimplementedOpcode, 'opcode $80 at $0000 is not implemented yet')
      end
    end

    context 'when the opcode is $90, SUB B, which is not implemented yet' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0x90)) }

      it 'refuses it, telling the opcode and its address' do
        expect { cpu.step }
          .to raise_error(described_class::UnimplementedOpcode, 'opcode $90 at $0000 is not implemented yet')
      end
    end

    context 'when the opcode is $A0, AND B, which is not implemented yet' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0xA0)) }

      it 'refuses it, telling the opcode and its address' do
        expect { cpu.step }
          .to raise_error(described_class::UnimplementedOpcode, 'opcode $A0 at $0000 is not implemented yet')
      end
    end

    context 'when the opcode is $B0, OR B, which is not implemented yet' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0xB0)) }

      it 'refuses it, telling the opcode and its address' do
        expect { cpu.step }
          .to raise_error(described_class::UnimplementedOpcode, 'opcode $B0 at $0000 is not implemented yet')
      end
    end

    context 'when the opcode is $CB, the prefix of the second table, which is not implemented yet' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0xCB)) }

      it 'refuses it, telling the opcode and its address' do
        expect { cpu.step }
          .to raise_error(described_class::UnimplementedOpcode, 'opcode $CB at $0000 is not implemented yet')
      end
    end

    context 'when the opcode is $D0, RET NC, which is not implemented yet' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0xD0)) }

      it 'refuses it, telling the opcode and its address' do
        expect { cpu.step }
          .to raise_error(described_class::UnimplementedOpcode, 'opcode $D0 at $0000 is not implemented yet')
      end
    end

    context 'when the opcode is $E6, AND n, which is not implemented yet' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0xE6)) }

      it 'refuses it, telling the opcode and its address' do
        expect { cpu.step }
          .to raise_error(described_class::UnimplementedOpcode, 'opcode $E6 at $0000 is not implemented yet')
      end
    end

    context 'when the opcode is $F3, DI, which is not implemented yet' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0xF3)) }

      it 'refuses it, telling the opcode and its address' do
        expect { cpu.step }
          .to raise_error(described_class::UnimplementedOpcode, 'opcode $F3 at $0000 is not implemented yet')
      end
    end

    context 'when the instruction is at $FFFF, the last address' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0xFFFF => 0x00), registers:) }

      let(:registers) { described_class::Registers.new(program_counter: 0xFFFF) }

      it 'goes on at $0000' do
        cpu.step

        expect(cpu.registers.program_counter).to eq(0x0000)
      end
    end

    # What each opcode is: https://gekkio.fi/files/gb-docs/gbctr.pdf, table A.1. What it does: the cases of
    # https://github.com/SingleStepTests/sm83.
    context 'when the opcode is $00, NOP', test_rom: 'sm83/00.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/00.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/00.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $01, LD BC, nn', test_rom: 'sm83/01.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/01.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/01.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $02, LD (BC), A', test_rom: 'sm83/02.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/02.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/02.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $06, LD B, n', test_rom: 'sm83/06.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/06.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/06.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $08, LD (nn), SP', test_rom: 'sm83/08.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/08.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/08.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $0A, LD A, (BC)', test_rom: 'sm83/0a.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/0a.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/0a.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $0E, LD C, n', test_rom: 'sm83/0e.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/0e.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/0e.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $11, LD DE, nn', test_rom: 'sm83/11.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/11.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/11.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $12, LD (DE), A', test_rom: 'sm83/12.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/12.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/12.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $16, LD D, n', test_rom: 'sm83/16.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/16.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/16.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $1A, LD A, (DE)', test_rom: 'sm83/1a.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/1a.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/1a.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $1E, LD E, n', test_rom: 'sm83/1e.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/1e.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/1e.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $21, LD HL, nn', test_rom: 'sm83/21.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/21.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/21.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $22, LD (HL+), A', test_rom: 'sm83/22.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/22.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/22.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $26, LD H, n', test_rom: 'sm83/26.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/26.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/26.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $2A, LD A, (HL+)', test_rom: 'sm83/2a.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/2a.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/2a.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $2E, LD L, n', test_rom: 'sm83/2e.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/2e.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/2e.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $31, LD SP, nn', test_rom: 'sm83/31.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/31.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/31.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $32, LD (HL-), A', test_rom: 'sm83/32.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/32.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/32.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $36, LD (HL), n', test_rom: 'sm83/36.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/36.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/36.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $3A, LD A, (HL-)', test_rom: 'sm83/3a.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/3a.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/3a.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $3E, LD A, n', test_rom: 'sm83/3e.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/3e.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/3e.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $40, LD B, B', test_rom: 'sm83/40.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/40.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/40.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $41, LD B, C', test_rom: 'sm83/41.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/41.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/41.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $42, LD B, D', test_rom: 'sm83/42.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/42.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/42.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $43, LD B, E', test_rom: 'sm83/43.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/43.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/43.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $44, LD B, H', test_rom: 'sm83/44.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/44.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/44.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $45, LD B, L', test_rom: 'sm83/45.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/45.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/45.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $46, LD B, (HL)', test_rom: 'sm83/46.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/46.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/46.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $47, LD B, A', test_rom: 'sm83/47.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/47.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/47.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $48, LD C, B', test_rom: 'sm83/48.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/48.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/48.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $49, LD C, C', test_rom: 'sm83/49.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/49.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/49.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $4A, LD C, D', test_rom: 'sm83/4a.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/4a.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/4a.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $4B, LD C, E', test_rom: 'sm83/4b.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/4b.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/4b.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $4C, LD C, H', test_rom: 'sm83/4c.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/4c.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/4c.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $4D, LD C, L', test_rom: 'sm83/4d.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/4d.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/4d.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $4E, LD C, (HL)', test_rom: 'sm83/4e.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/4e.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/4e.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $4F, LD C, A', test_rom: 'sm83/4f.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/4f.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/4f.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $50, LD D, B', test_rom: 'sm83/50.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/50.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/50.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $51, LD D, C', test_rom: 'sm83/51.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/51.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/51.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $52, LD D, D', test_rom: 'sm83/52.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/52.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/52.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $53, LD D, E', test_rom: 'sm83/53.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/53.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/53.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $54, LD D, H', test_rom: 'sm83/54.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/54.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/54.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $55, LD D, L', test_rom: 'sm83/55.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/55.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/55.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $56, LD D, (HL)', test_rom: 'sm83/56.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/56.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/56.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $57, LD D, A', test_rom: 'sm83/57.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/57.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/57.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $58, LD E, B', test_rom: 'sm83/58.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/58.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/58.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $59, LD E, C', test_rom: 'sm83/59.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/59.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/59.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $5A, LD E, D', test_rom: 'sm83/5a.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/5a.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/5a.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $5B, LD E, E', test_rom: 'sm83/5b.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/5b.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/5b.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $5C, LD E, H', test_rom: 'sm83/5c.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/5c.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/5c.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $5D, LD E, L', test_rom: 'sm83/5d.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/5d.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/5d.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $5E, LD E, (HL)', test_rom: 'sm83/5e.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/5e.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/5e.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $5F, LD E, A', test_rom: 'sm83/5f.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/5f.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/5f.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $60, LD H, B', test_rom: 'sm83/60.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/60.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/60.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $61, LD H, C', test_rom: 'sm83/61.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/61.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/61.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $62, LD H, D', test_rom: 'sm83/62.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/62.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/62.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $63, LD H, E', test_rom: 'sm83/63.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/63.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/63.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $64, LD H, H', test_rom: 'sm83/64.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/64.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/64.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $65, LD H, L', test_rom: 'sm83/65.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/65.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/65.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $66, LD H, (HL)', test_rom: 'sm83/66.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/66.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/66.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $67, LD H, A', test_rom: 'sm83/67.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/67.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/67.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $68, LD L, B', test_rom: 'sm83/68.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/68.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/68.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $69, LD L, C', test_rom: 'sm83/69.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/69.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/69.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $6A, LD L, D', test_rom: 'sm83/6a.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/6a.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/6a.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $6B, LD L, E', test_rom: 'sm83/6b.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/6b.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/6b.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $6C, LD L, H', test_rom: 'sm83/6c.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/6c.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/6c.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $6D, LD L, L', test_rom: 'sm83/6d.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/6d.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/6d.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $6E, LD L, (HL)', test_rom: 'sm83/6e.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/6e.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/6e.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $6F, LD L, A', test_rom: 'sm83/6f.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/6f.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/6f.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $70, LD (HL), B', test_rom: 'sm83/70.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/70.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/70.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $71, LD (HL), C', test_rom: 'sm83/71.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/71.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/71.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $72, LD (HL), D', test_rom: 'sm83/72.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/72.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/72.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $73, LD (HL), E', test_rom: 'sm83/73.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/73.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/73.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $74, LD (HL), H', test_rom: 'sm83/74.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/74.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/74.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $75, LD (HL), L', test_rom: 'sm83/75.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/75.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/75.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $77, LD (HL), A', test_rom: 'sm83/77.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/77.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/77.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $78, LD A, B', test_rom: 'sm83/78.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/78.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/78.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $79, LD A, C', test_rom: 'sm83/79.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/79.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/79.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $7A, LD A, D', test_rom: 'sm83/7a.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/7a.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/7a.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $7B, LD A, E', test_rom: 'sm83/7b.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/7b.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/7b.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $7C, LD A, H', test_rom: 'sm83/7c.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/7c.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/7c.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $7D, LD A, L', test_rom: 'sm83/7d.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/7d.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/7d.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $7E, LD A, (HL)', test_rom: 'sm83/7e.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/7e.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/7e.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $7F, LD A, A', test_rom: 'sm83/7f.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/7f.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/7f.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $C1, POP BC', test_rom: 'sm83/c1.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/c1.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/c1.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $C5, PUSH BC', test_rom: 'sm83/c5.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/c5.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/c5.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $D1, POP DE', test_rom: 'sm83/d1.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/d1.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/d1.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $D5, PUSH DE', test_rom: 'sm83/d5.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/d5.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/d5.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $E0, LDH (n), A', test_rom: 'sm83/e0.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/e0.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/e0.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $E1, POP HL', test_rom: 'sm83/e1.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/e1.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/e1.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $E2, LDH (C), A', test_rom: 'sm83/e2.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/e2.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/e2.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $E5, PUSH HL', test_rom: 'sm83/e5.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/e5.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/e5.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $EA, LD (nn), A', test_rom: 'sm83/ea.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/ea.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/ea.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $F0, LDH A, (n)', test_rom: 'sm83/f0.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/f0.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/f0.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $F1, POP AF', test_rom: 'sm83/f1.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/f1.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/f1.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $F2, LDH A, (C)', test_rom: 'sm83/f2.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/f2.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/f2.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $F5, PUSH AF', test_rom: 'sm83/f5.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/f5.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/f5.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $F8, LD HL, SP+e', test_rom: 'sm83/f8.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/f8.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/f8.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $F9, LD SP, HL', test_rom: 'sm83/f9.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/f9.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/f9.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $FA, LD A, (nn)', test_rom: 'sm83/fa.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/fa.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/fa.json'))).to agree_with_the_cpu }
    end

    # The half-carry and the carry come from the low byte of the stack pointer plus the operand, as if both had no sign:
    # https://gekkio.fi/files/gb-docs/gbctr.pdf, 7.3, "LD HL, SP+e", and https://rgbds.gbdev.io/docs/gbz80.7.
    context 'when LD HL, SP+e adds to the stack pointer' do
      subject(:cpu) { described_class.new(bus:, registers:) }

      context 'and the low byte does not carry' do
        let(:bus) { FlatBus.new(0xC000 => 0xF8, 0xC001 => 0x22) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, stack_pointer: 0xC011, flags: 0xF0) }

        it 'turns every flag off' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_h: 0xC0, register_l: 0x33, flags: 0x00)
        end
      end

      context 'and only bit 3 carries' do
        let(:bus) { FlatBus.new(0xC000 => 0xF8, 0xC001 => 0x01) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, stack_pointer: 0xC00F, flags: 0x00) }

        it 'turns the half-carry flag on alone' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_h: 0xC0, register_l: 0x10, flags: 0x20)
        end
      end

      context 'and only bit 7 carries' do
        let(:bus) { FlatBus.new(0xC000 => 0xF8, 0xC001 => 0x10) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, stack_pointer: 0xC0F0, flags: 0x00) }

        it 'turns the carry flag on alone' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_h: 0xC1, register_l: 0x00, flags: 0x10)
        end
      end

      context 'and both bits carry' do
        let(:bus) { FlatBus.new(0xC000 => 0xF8, 0xC001 => 0x01) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, stack_pointer: 0xC0FF, flags: 0x00) }

        it 'turns the half-carry and the carry flags on' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_h: 0xC1, register_l: 0x00, flags: 0x30)
        end
      end

      context 'and the operand is negative, with no carry' do
        let(:bus) { FlatBus.new(0xC000 => 0xF8, 0xC001 => 0xFF) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, stack_pointer: 0xC000, flags: 0xF0) }

        it 'subtracts, and turns every flag off' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_h: 0xBF, register_l: 0xFF, flags: 0x00)
        end
      end

      context 'and the operand is negative, with both carries' do
        let(:bus) { FlatBus.new(0xC000 => 0xF8, 0xC001 => 0xFF) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, stack_pointer: 0xC001, flags: 0x00) }

        it 'subtracts, and turns the half-carry and the carry flags on' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_h: 0xC0, register_l: 0x00, flags: 0x30)
        end
      end

      context 'and the result is zero' do
        let(:bus) { FlatBus.new(0xC000 => 0xF8, 0xC001 => 0x01) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, stack_pointer: 0xFFFF, flags: 0x80) }

        it 'leaves the zero flag off' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_h: 0x00, register_l: 0x00, flags: 0x30)
        end
      end
    end

    # https://rgbds.gbdev.io/docs/gbz80.7, "POP AF"
    context 'when POP AF takes a byte with the low 4 bits on' do
      subject(:cpu) { described_class.new(bus:, registers:) }

      let(:bus) { FlatBus.new(0xC000 => 0xF1, 0xD000 => 0x5F, 0xD001 => 0x12) }
      let(:registers) { described_class::Registers.new(program_counter: 0xC000, stack_pointer: 0xD000, flags: 0xA0) }

      it 'replaces the four flags, and drops the low 4 bits' do
        cpu.step

        expect(cpu.registers).to have_attributes(accumulator: 0x12, flags: 0x50)
      end
    end

    # The pairs, the stack pointer and the addresses have 16 bits: https://gekkio.fi/files/gb-docs/gbctr.pdf, chapter 5.
    context 'when LD A, (HL+) reads the last address' do
      subject(:cpu) { described_class.new(bus:, registers:) }

      let(:bus) { FlatBus.new(0xC000 => 0x2A) }
      let(:registers) { described_class::Registers.new(program_counter: 0xC000, register_h: 0xFF, register_l: 0xFF) }

      it 'leaves HL at $0000' do
        cpu.step

        expect(cpu.registers).to have_attributes(register_h: 0x00, register_l: 0x00)
      end
    end

    context 'when LD A, (HL-) reads the first address' do
      subject(:cpu) { described_class.new(bus:, registers:) }

      let(:bus) { FlatBus.new(0xC000 => 0x3A) }
      let(:registers) { described_class::Registers.new(program_counter: 0xC000, register_h: 0x00, register_l: 0x00) }

      it 'leaves HL at $FFFF' do
        cpu.step

        expect(cpu.registers).to have_attributes(register_h: 0xFF, register_l: 0xFF)
      end
    end

    context 'when LD (nn), SP writes to the last address' do
      subject(:cpu) { described_class.new(bus:, registers:) }

      let(:bus) { FlatBus.new(0xC000 => 0x08, 0xC001 => 0xFF, 0xC002 => 0xFF) }
      let(:registers) { described_class::Registers.new(program_counter: 0xC000, stack_pointer: 0x1234) }

      it 'writes the high byte to $0000' do
        cpu.step

        expect(bus.bytes).to include(0xFFFF => 0x34, 0x0000 => 0x12)
      end
    end

    context 'when PUSH BC finds the stack pointer at $0000' do
      subject(:cpu) { described_class.new(bus:, registers:) }

      let(:bus) { FlatBus.new(0xC000 => 0xC5) }
      let(:registers) { described_class::Registers.new(program_counter: 0xC000, register_b: 0x12, register_c: 0x34) }

      it 'writes to the last two addresses', :aggregate_failures do
        cpu.step

        expect(bus.bytes).to include(0xFFFF => 0x12, 0xFFFE => 0x34)
        expect(cpu.registers.stack_pointer).to eq(0xFFFE)
      end
    end

    context 'when POP BC finds the stack pointer at $FFFF' do
      subject(:cpu) { described_class.new(bus:, registers:) }

      let(:bus) { FlatBus.new(0xC000 => 0xC1, 0xFFFF => 0x34, 0x0000 => 0x12) }
      let(:registers) { described_class::Registers.new(program_counter: 0xC000, stack_pointer: 0xFFFF) }

      it 'reads the high byte from $0000' do
        cpu.step

        expect(cpu.registers).to have_attributes(register_b: 0x12, register_c: 0x34, stack_pointer: 0x0001)
      end
    end

    # The rule of the hot paths (docs/architecture.md). Each opcode is followed by two zeros, which are its operand or
    # NOPs. The program is in ROM, so its own writes cannot change it, and it is long enough for every step to run it.
    context 'when a program with every instruction runs on the real bus' do
      subject(:cpu) { described_class.new(bus:, registers: described_class::Registers.new(program_counter: 0x0150)) }

      let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(replaced_bytes: program)) }
      let(:program) do
        (opcodes.flat_map { |opcode| [opcode, 0x00, 0x00] } * 10)
          .each_with_index
          .to_h { |byte, position| [0x0150 + position, byte] }
      end
      let(:opcodes) do
        [
          0x00, # NOP
          0x08, # LD (nn), SP
          *(0x01..0x31).step(0x10), # pairs from an operand
          *(0x02..0x3A).step(0x08), # A to and from the address in a pair
          *(0x06..0x3E).step(0x08), # registers from an operand
          *0x40..0x75, # between registers; $76 is HALT
          *0x77..0x7F,
          *(0xC1..0xF1).step(0x10), # POP
          *(0xC5..0xF5).step(0x10), # PUSH
          *(0xE0..0xF0).step(0x10), # LDH with an operand
          *(0xE2..0xF2).step(0x10), # LDH with C
          *(0xEA..0xFA).step(0x10), # A to and from an address
          0xF8, # LD HL, SP+e
          0xF9 # LD SP, HL
        ]
      end

      it('creates no object') { expect { 1_000.times { cpu.step } }.to allocate_nothing }
    end
  end
end

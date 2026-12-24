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
  end
end

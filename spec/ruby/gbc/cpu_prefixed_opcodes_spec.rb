# frozen_string_literal: true

RSpec.describe Ruby::Gbc::Cpu do
  describe '#step' do
    # What each opcode is: https://gekkio.fi/files/gb-docs/gbctr.pdf, table A.2. What it does: the cases of
    # https://github.com/SingleStepTests/sm83.
    context 'when the opcode is $CB $00, RLC B', test_rom: 'sm83/cb 00.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 00.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 00.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $01, RLC C', test_rom: 'sm83/cb 01.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 01.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 01.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $02, RLC D', test_rom: 'sm83/cb 02.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 02.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 02.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $03, RLC E', test_rom: 'sm83/cb 03.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 03.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 03.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $04, RLC H', test_rom: 'sm83/cb 04.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 04.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 04.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $05, RLC L', test_rom: 'sm83/cb 05.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 05.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 05.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $06, RLC (HL)', test_rom: 'sm83/cb 06.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 06.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 06.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $07, RLC A', test_rom: 'sm83/cb 07.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 07.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 07.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $08, RRC B', test_rom: 'sm83/cb 08.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 08.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 08.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $09, RRC C', test_rom: 'sm83/cb 09.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 09.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 09.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $0A, RRC D', test_rom: 'sm83/cb 0a.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 0a.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 0a.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $0B, RRC E', test_rom: 'sm83/cb 0b.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 0b.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 0b.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $0C, RRC H', test_rom: 'sm83/cb 0c.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 0c.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 0c.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $0D, RRC L', test_rom: 'sm83/cb 0d.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 0d.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 0d.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $0E, RRC (HL)', test_rom: 'sm83/cb 0e.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 0e.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 0e.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $0F, RRC A', test_rom: 'sm83/cb 0f.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 0f.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 0f.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $10, RL B', test_rom: 'sm83/cb 10.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 10.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 10.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $11, RL C', test_rom: 'sm83/cb 11.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 11.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 11.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $12, RL D', test_rom: 'sm83/cb 12.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 12.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 12.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $13, RL E', test_rom: 'sm83/cb 13.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 13.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 13.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $14, RL H', test_rom: 'sm83/cb 14.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 14.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 14.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $15, RL L', test_rom: 'sm83/cb 15.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 15.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 15.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $16, RL (HL)', test_rom: 'sm83/cb 16.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 16.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 16.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $17, RL A', test_rom: 'sm83/cb 17.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 17.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 17.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $18, RR B', test_rom: 'sm83/cb 18.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 18.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 18.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $19, RR C', test_rom: 'sm83/cb 19.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 19.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 19.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $1A, RR D', test_rom: 'sm83/cb 1a.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 1a.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 1a.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $1B, RR E', test_rom: 'sm83/cb 1b.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 1b.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 1b.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $1C, RR H', test_rom: 'sm83/cb 1c.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 1c.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 1c.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $1D, RR L', test_rom: 'sm83/cb 1d.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 1d.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 1d.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $1E, RR (HL)', test_rom: 'sm83/cb 1e.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 1e.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 1e.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $1F, RR A', test_rom: 'sm83/cb 1f.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 1f.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 1f.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $20, SLA B', test_rom: 'sm83/cb 20.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 20.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 20.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $21, SLA C', test_rom: 'sm83/cb 21.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 21.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 21.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $22, SLA D', test_rom: 'sm83/cb 22.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 22.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 22.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $23, SLA E', test_rom: 'sm83/cb 23.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 23.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 23.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $24, SLA H', test_rom: 'sm83/cb 24.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 24.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 24.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $25, SLA L', test_rom: 'sm83/cb 25.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 25.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 25.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $26, SLA (HL)', test_rom: 'sm83/cb 26.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 26.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 26.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $27, SLA A', test_rom: 'sm83/cb 27.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 27.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 27.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $28, SRA B', test_rom: 'sm83/cb 28.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 28.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 28.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $29, SRA C', test_rom: 'sm83/cb 29.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 29.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 29.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $2A, SRA D', test_rom: 'sm83/cb 2a.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 2a.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 2a.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $2B, SRA E', test_rom: 'sm83/cb 2b.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 2b.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 2b.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $2C, SRA H', test_rom: 'sm83/cb 2c.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 2c.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 2c.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $2D, SRA L', test_rom: 'sm83/cb 2d.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 2d.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 2d.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $2E, SRA (HL)', test_rom: 'sm83/cb 2e.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 2e.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 2e.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $2F, SRA A', test_rom: 'sm83/cb 2f.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 2f.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 2f.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $30, SWAP B', test_rom: 'sm83/cb 30.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 30.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 30.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $31, SWAP C', test_rom: 'sm83/cb 31.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 31.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 31.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $32, SWAP D', test_rom: 'sm83/cb 32.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 32.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 32.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $33, SWAP E', test_rom: 'sm83/cb 33.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 33.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 33.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $34, SWAP H', test_rom: 'sm83/cb 34.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 34.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 34.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $35, SWAP L', test_rom: 'sm83/cb 35.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 35.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 35.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $36, SWAP (HL)', test_rom: 'sm83/cb 36.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 36.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 36.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $37, SWAP A', test_rom: 'sm83/cb 37.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 37.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 37.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $38, SRL B', test_rom: 'sm83/cb 38.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 38.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 38.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $39, SRL C', test_rom: 'sm83/cb 39.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 39.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 39.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $3A, SRL D', test_rom: 'sm83/cb 3a.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 3a.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 3a.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $3B, SRL E', test_rom: 'sm83/cb 3b.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 3b.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 3b.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $3C, SRL H', test_rom: 'sm83/cb 3c.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 3c.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 3c.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $3D, SRL L', test_rom: 'sm83/cb 3d.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 3d.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 3d.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $3E, SRL (HL)', test_rom: 'sm83/cb 3e.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 3e.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 3e.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $3F, SRL A', test_rom: 'sm83/cb 3f.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 3f.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 3f.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $40, BIT 0, B', test_rom: 'sm83/cb 40.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 40.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 40.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $41, BIT 0, C', test_rom: 'sm83/cb 41.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 41.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 41.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $42, BIT 0, D', test_rom: 'sm83/cb 42.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 42.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 42.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $43, BIT 0, E', test_rom: 'sm83/cb 43.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 43.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 43.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $44, BIT 0, H', test_rom: 'sm83/cb 44.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 44.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 44.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $45, BIT 0, L', test_rom: 'sm83/cb 45.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 45.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 45.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $46, BIT 0, (HL)', test_rom: 'sm83/cb 46.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 46.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 46.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $47, BIT 0, A', test_rom: 'sm83/cb 47.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 47.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 47.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $48, BIT 1, B', test_rom: 'sm83/cb 48.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 48.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 48.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $49, BIT 1, C', test_rom: 'sm83/cb 49.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 49.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 49.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $4A, BIT 1, D', test_rom: 'sm83/cb 4a.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 4a.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 4a.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $4B, BIT 1, E', test_rom: 'sm83/cb 4b.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 4b.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 4b.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $4C, BIT 1, H', test_rom: 'sm83/cb 4c.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 4c.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 4c.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $4D, BIT 1, L', test_rom: 'sm83/cb 4d.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 4d.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 4d.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $4E, BIT 1, (HL)', test_rom: 'sm83/cb 4e.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 4e.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 4e.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $4F, BIT 1, A', test_rom: 'sm83/cb 4f.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 4f.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 4f.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $50, BIT 2, B', test_rom: 'sm83/cb 50.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 50.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 50.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $51, BIT 2, C', test_rom: 'sm83/cb 51.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 51.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 51.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $52, BIT 2, D', test_rom: 'sm83/cb 52.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 52.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 52.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $53, BIT 2, E', test_rom: 'sm83/cb 53.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 53.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 53.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $54, BIT 2, H', test_rom: 'sm83/cb 54.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 54.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 54.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $55, BIT 2, L', test_rom: 'sm83/cb 55.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 55.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 55.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $56, BIT 2, (HL)', test_rom: 'sm83/cb 56.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 56.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 56.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $57, BIT 2, A', test_rom: 'sm83/cb 57.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 57.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 57.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $58, BIT 3, B', test_rom: 'sm83/cb 58.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 58.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 58.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $59, BIT 3, C', test_rom: 'sm83/cb 59.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 59.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 59.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $5A, BIT 3, D', test_rom: 'sm83/cb 5a.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 5a.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 5a.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $5B, BIT 3, E', test_rom: 'sm83/cb 5b.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 5b.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 5b.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $5C, BIT 3, H', test_rom: 'sm83/cb 5c.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 5c.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 5c.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $5D, BIT 3, L', test_rom: 'sm83/cb 5d.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 5d.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 5d.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $5E, BIT 3, (HL)', test_rom: 'sm83/cb 5e.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 5e.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 5e.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $5F, BIT 3, A', test_rom: 'sm83/cb 5f.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 5f.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 5f.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $60, BIT 4, B', test_rom: 'sm83/cb 60.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 60.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 60.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $61, BIT 4, C', test_rom: 'sm83/cb 61.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 61.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 61.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $62, BIT 4, D', test_rom: 'sm83/cb 62.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 62.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 62.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $63, BIT 4, E', test_rom: 'sm83/cb 63.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 63.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 63.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $64, BIT 4, H', test_rom: 'sm83/cb 64.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 64.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 64.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $65, BIT 4, L', test_rom: 'sm83/cb 65.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 65.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 65.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $66, BIT 4, (HL)', test_rom: 'sm83/cb 66.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 66.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 66.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $67, BIT 4, A', test_rom: 'sm83/cb 67.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 67.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 67.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $68, BIT 5, B', test_rom: 'sm83/cb 68.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 68.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 68.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $69, BIT 5, C', test_rom: 'sm83/cb 69.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 69.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 69.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $6A, BIT 5, D', test_rom: 'sm83/cb 6a.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 6a.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 6a.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $6B, BIT 5, E', test_rom: 'sm83/cb 6b.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 6b.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 6b.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $6C, BIT 5, H', test_rom: 'sm83/cb 6c.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 6c.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 6c.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $6D, BIT 5, L', test_rom: 'sm83/cb 6d.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 6d.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 6d.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $6E, BIT 5, (HL)', test_rom: 'sm83/cb 6e.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 6e.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 6e.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $6F, BIT 5, A', test_rom: 'sm83/cb 6f.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 6f.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 6f.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $70, BIT 6, B', test_rom: 'sm83/cb 70.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 70.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 70.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $71, BIT 6, C', test_rom: 'sm83/cb 71.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 71.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 71.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $72, BIT 6, D', test_rom: 'sm83/cb 72.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 72.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 72.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $73, BIT 6, E', test_rom: 'sm83/cb 73.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 73.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 73.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $74, BIT 6, H', test_rom: 'sm83/cb 74.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 74.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 74.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $75, BIT 6, L', test_rom: 'sm83/cb 75.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 75.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 75.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $76, BIT 6, (HL)', test_rom: 'sm83/cb 76.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 76.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 76.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $77, BIT 6, A', test_rom: 'sm83/cb 77.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 77.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 77.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $78, BIT 7, B', test_rom: 'sm83/cb 78.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 78.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 78.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $79, BIT 7, C', test_rom: 'sm83/cb 79.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 79.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 79.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $7A, BIT 7, D', test_rom: 'sm83/cb 7a.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 7a.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 7a.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $7B, BIT 7, E', test_rom: 'sm83/cb 7b.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 7b.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 7b.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $7C, BIT 7, H', test_rom: 'sm83/cb 7c.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 7c.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 7c.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $7D, BIT 7, L', test_rom: 'sm83/cb 7d.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 7d.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 7d.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $7E, BIT 7, (HL)', test_rom: 'sm83/cb 7e.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 7e.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 7e.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $7F, BIT 7, A', test_rom: 'sm83/cb 7f.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 7f.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 7f.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $80, RES 0, B', test_rom: 'sm83/cb 80.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 80.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 80.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $81, RES 0, C', test_rom: 'sm83/cb 81.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 81.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 81.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $82, RES 0, D', test_rom: 'sm83/cb 82.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 82.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 82.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $83, RES 0, E', test_rom: 'sm83/cb 83.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 83.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 83.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $84, RES 0, H', test_rom: 'sm83/cb 84.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 84.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 84.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $85, RES 0, L', test_rom: 'sm83/cb 85.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 85.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 85.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $86, RES 0, (HL)', test_rom: 'sm83/cb 86.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 86.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 86.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $87, RES 0, A', test_rom: 'sm83/cb 87.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 87.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 87.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $88, RES 1, B', test_rom: 'sm83/cb 88.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 88.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 88.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $89, RES 1, C', test_rom: 'sm83/cb 89.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 89.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 89.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $8A, RES 1, D', test_rom: 'sm83/cb 8a.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 8a.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 8a.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $8B, RES 1, E', test_rom: 'sm83/cb 8b.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 8b.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 8b.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $8C, RES 1, H', test_rom: 'sm83/cb 8c.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 8c.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 8c.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $8D, RES 1, L', test_rom: 'sm83/cb 8d.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 8d.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 8d.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $8E, RES 1, (HL)', test_rom: 'sm83/cb 8e.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 8e.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 8e.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $8F, RES 1, A', test_rom: 'sm83/cb 8f.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 8f.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 8f.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $90, RES 2, B', test_rom: 'sm83/cb 90.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 90.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 90.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $91, RES 2, C', test_rom: 'sm83/cb 91.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 91.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 91.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $92, RES 2, D', test_rom: 'sm83/cb 92.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 92.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 92.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $93, RES 2, E', test_rom: 'sm83/cb 93.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 93.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 93.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $94, RES 2, H', test_rom: 'sm83/cb 94.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 94.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 94.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $95, RES 2, L', test_rom: 'sm83/cb 95.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 95.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 95.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $96, RES 2, (HL)', test_rom: 'sm83/cb 96.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 96.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 96.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $97, RES 2, A', test_rom: 'sm83/cb 97.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 97.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 97.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $98, RES 3, B', test_rom: 'sm83/cb 98.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 98.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 98.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $99, RES 3, C', test_rom: 'sm83/cb 99.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 99.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 99.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $9A, RES 3, D', test_rom: 'sm83/cb 9a.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 9a.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 9a.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $9B, RES 3, E', test_rom: 'sm83/cb 9b.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 9b.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 9b.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $9C, RES 3, H', test_rom: 'sm83/cb 9c.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 9c.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 9c.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $9D, RES 3, L', test_rom: 'sm83/cb 9d.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 9d.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 9d.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $9E, RES 3, (HL)', test_rom: 'sm83/cb 9e.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 9e.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 9e.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $9F, RES 3, A', test_rom: 'sm83/cb 9f.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb 9f.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb 9f.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $A0, RES 4, B', test_rom: 'sm83/cb a0.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb a0.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb a0.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $A1, RES 4, C', test_rom: 'sm83/cb a1.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb a1.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb a1.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $A2, RES 4, D', test_rom: 'sm83/cb a2.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb a2.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb a2.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $A3, RES 4, E', test_rom: 'sm83/cb a3.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb a3.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb a3.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $A4, RES 4, H', test_rom: 'sm83/cb a4.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb a4.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb a4.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $A5, RES 4, L', test_rom: 'sm83/cb a5.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb a5.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb a5.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $A6, RES 4, (HL)', test_rom: 'sm83/cb a6.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb a6.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb a6.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $A7, RES 4, A', test_rom: 'sm83/cb a7.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb a7.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb a7.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $A8, RES 5, B', test_rom: 'sm83/cb a8.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb a8.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb a8.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $A9, RES 5, C', test_rom: 'sm83/cb a9.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb a9.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb a9.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $AA, RES 5, D', test_rom: 'sm83/cb aa.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb aa.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb aa.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $AB, RES 5, E', test_rom: 'sm83/cb ab.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb ab.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb ab.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $AC, RES 5, H', test_rom: 'sm83/cb ac.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb ac.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb ac.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $AD, RES 5, L', test_rom: 'sm83/cb ad.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb ad.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb ad.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $AE, RES 5, (HL)', test_rom: 'sm83/cb ae.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb ae.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb ae.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $AF, RES 5, A', test_rom: 'sm83/cb af.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb af.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb af.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $B0, RES 6, B', test_rom: 'sm83/cb b0.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb b0.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb b0.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $B1, RES 6, C', test_rom: 'sm83/cb b1.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb b1.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb b1.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $B2, RES 6, D', test_rom: 'sm83/cb b2.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb b2.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb b2.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $B3, RES 6, E', test_rom: 'sm83/cb b3.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb b3.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb b3.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $B4, RES 6, H', test_rom: 'sm83/cb b4.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb b4.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb b4.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $B5, RES 6, L', test_rom: 'sm83/cb b5.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb b5.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb b5.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $B6, RES 6, (HL)', test_rom: 'sm83/cb b6.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb b6.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb b6.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $B7, RES 6, A', test_rom: 'sm83/cb b7.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb b7.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb b7.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $B8, RES 7, B', test_rom: 'sm83/cb b8.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb b8.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb b8.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $B9, RES 7, C', test_rom: 'sm83/cb b9.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb b9.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb b9.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $BA, RES 7, D', test_rom: 'sm83/cb ba.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb ba.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb ba.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $BB, RES 7, E', test_rom: 'sm83/cb bb.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb bb.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb bb.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $BC, RES 7, H', test_rom: 'sm83/cb bc.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb bc.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb bc.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $BD, RES 7, L', test_rom: 'sm83/cb bd.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb bd.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb bd.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $BE, RES 7, (HL)', test_rom: 'sm83/cb be.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb be.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb be.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $BF, RES 7, A', test_rom: 'sm83/cb bf.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb bf.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb bf.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $C0, SET 0, B', test_rom: 'sm83/cb c0.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb c0.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb c0.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $C1, SET 0, C', test_rom: 'sm83/cb c1.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb c1.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb c1.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $C2, SET 0, D', test_rom: 'sm83/cb c2.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb c2.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb c2.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $C3, SET 0, E', test_rom: 'sm83/cb c3.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb c3.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb c3.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $C4, SET 0, H', test_rom: 'sm83/cb c4.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb c4.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb c4.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $C5, SET 0, L', test_rom: 'sm83/cb c5.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb c5.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb c5.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $C6, SET 0, (HL)', test_rom: 'sm83/cb c6.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb c6.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb c6.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $C7, SET 0, A', test_rom: 'sm83/cb c7.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb c7.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb c7.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $C8, SET 1, B', test_rom: 'sm83/cb c8.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb c8.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb c8.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $C9, SET 1, C', test_rom: 'sm83/cb c9.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb c9.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb c9.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $CA, SET 1, D', test_rom: 'sm83/cb ca.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb ca.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb ca.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $CB, SET 1, E', test_rom: 'sm83/cb cb.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb cb.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb cb.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $CC, SET 1, H', test_rom: 'sm83/cb cc.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb cc.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb cc.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $CD, SET 1, L', test_rom: 'sm83/cb cd.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb cd.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb cd.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $CE, SET 1, (HL)', test_rom: 'sm83/cb ce.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb ce.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb ce.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $CF, SET 1, A', test_rom: 'sm83/cb cf.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb cf.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb cf.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $D0, SET 2, B', test_rom: 'sm83/cb d0.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb d0.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb d0.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $D1, SET 2, C', test_rom: 'sm83/cb d1.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb d1.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb d1.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $D2, SET 2, D', test_rom: 'sm83/cb d2.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb d2.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb d2.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $D3, SET 2, E', test_rom: 'sm83/cb d3.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb d3.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb d3.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $D4, SET 2, H', test_rom: 'sm83/cb d4.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb d4.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb d4.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $D5, SET 2, L', test_rom: 'sm83/cb d5.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb d5.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb d5.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $D6, SET 2, (HL)', test_rom: 'sm83/cb d6.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb d6.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb d6.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $D7, SET 2, A', test_rom: 'sm83/cb d7.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb d7.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb d7.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $D8, SET 3, B', test_rom: 'sm83/cb d8.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb d8.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb d8.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $D9, SET 3, C', test_rom: 'sm83/cb d9.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb d9.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb d9.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $DA, SET 3, D', test_rom: 'sm83/cb da.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb da.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb da.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $DB, SET 3, E', test_rom: 'sm83/cb db.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb db.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb db.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $DC, SET 3, H', test_rom: 'sm83/cb dc.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb dc.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb dc.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $DD, SET 3, L', test_rom: 'sm83/cb dd.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb dd.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb dd.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $DE, SET 3, (HL)', test_rom: 'sm83/cb de.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb de.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb de.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $DF, SET 3, A', test_rom: 'sm83/cb df.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb df.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb df.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $E0, SET 4, B', test_rom: 'sm83/cb e0.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb e0.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb e0.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $E1, SET 4, C', test_rom: 'sm83/cb e1.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb e1.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb e1.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $E2, SET 4, D', test_rom: 'sm83/cb e2.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb e2.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb e2.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $E3, SET 4, E', test_rom: 'sm83/cb e3.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb e3.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb e3.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $E4, SET 4, H', test_rom: 'sm83/cb e4.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb e4.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb e4.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $E5, SET 4, L', test_rom: 'sm83/cb e5.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb e5.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb e5.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $E6, SET 4, (HL)', test_rom: 'sm83/cb e6.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb e6.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb e6.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $E7, SET 4, A', test_rom: 'sm83/cb e7.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb e7.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb e7.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $E8, SET 5, B', test_rom: 'sm83/cb e8.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb e8.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb e8.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $E9, SET 5, C', test_rom: 'sm83/cb e9.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb e9.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb e9.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $EA, SET 5, D', test_rom: 'sm83/cb ea.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb ea.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb ea.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $EB, SET 5, E', test_rom: 'sm83/cb eb.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb eb.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb eb.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $EC, SET 5, H', test_rom: 'sm83/cb ec.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb ec.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb ec.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $ED, SET 5, L', test_rom: 'sm83/cb ed.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb ed.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb ed.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $EE, SET 5, (HL)', test_rom: 'sm83/cb ee.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb ee.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb ee.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $EF, SET 5, A', test_rom: 'sm83/cb ef.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb ef.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb ef.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $F0, SET 6, B', test_rom: 'sm83/cb f0.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb f0.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb f0.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $F1, SET 6, C', test_rom: 'sm83/cb f1.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb f1.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb f1.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $F2, SET 6, D', test_rom: 'sm83/cb f2.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb f2.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb f2.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $F3, SET 6, E', test_rom: 'sm83/cb f3.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb f3.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb f3.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $F4, SET 6, H', test_rom: 'sm83/cb f4.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb f4.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb f4.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $F5, SET 6, L', test_rom: 'sm83/cb f5.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb f5.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb f5.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $F6, SET 6, (HL)', test_rom: 'sm83/cb f6.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb f6.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb f6.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $F7, SET 6, A', test_rom: 'sm83/cb f7.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb f7.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb f7.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $F8, SET 7, B', test_rom: 'sm83/cb f8.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb f8.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb f8.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $F9, SET 7, C', test_rom: 'sm83/cb f9.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb f9.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb f9.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $FA, SET 7, D', test_rom: 'sm83/cb fa.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb fa.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb fa.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $FB, SET 7, E', test_rom: 'sm83/cb fb.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb fb.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb fb.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $FC, SET 7, H', test_rom: 'sm83/cb fc.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb fc.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb fc.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $FD, SET 7, L', test_rom: 'sm83/cb fd.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb fd.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb fd.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $FE, SET 7, (HL)', test_rom: 'sm83/cb fe.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb fe.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb fe.json'))).to agree_with_the_cpu
      end
    end

    context 'when the opcode is $CB $FF, SET 7, A', test_rom: 'sm83/cb ff.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/cb ff.json'))).to agree_with_the_cpu }

      it 'agrees with all cases', :slow do
        expect(Sm83Cases.load(test_rom_path('sm83/cb ff.json'))).to agree_with_the_cpu
      end
    end

    # The flags of every trap below: https://rgbds.gbdev.io/docs/gbz80.7. The rotates of A in the main table turn the zero
    # flag off instead (cpu_arithmetic_spec.rb).
    context 'when a rotate gives zero' do
      subject(:cpu) { described_class.new(bus:, registers:) }

      context 'and it is RLC B' do
        let(:bus) { FlatBus.new(0xC000 => 0xCB, 0xC001 => 0x00) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, register_b: 0x00, flags: 0x70) }

        it 'turns the zero flag on alone' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_b: 0x00, flags: 0x80)
        end
      end

      context 'and it is RRC B' do
        let(:bus) { FlatBus.new(0xC000 => 0xCB, 0xC001 => 0x08) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, register_b: 0x00, flags: 0x70) }

        it 'turns the zero flag on alone' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_b: 0x00, flags: 0x80)
        end
      end

      context 'and it is RL B' do
        let(:bus) { FlatBus.new(0xC000 => 0xCB, 0xC001 => 0x10) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, register_b: 0x80, flags: 0x60) }

        it 'turns the zero and the carry flags on' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_b: 0x00, flags: 0x90)
        end
      end

      context 'and it is RR B' do
        let(:bus) { FlatBus.new(0xC000 => 0xCB, 0xC001 => 0x18) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, register_b: 0x01, flags: 0x60) }

        it 'turns the zero and the carry flags on' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_b: 0x00, flags: 0x90)
        end
      end
    end

    context 'when a byte with the highest and the lowest bits on is shifted' do
      subject(:cpu) { described_class.new(bus:, registers:) }

      context 'and it is by SLA B' do
        let(:bus) { FlatBus.new(0xC000 => 0xCB, 0xC001 => 0x20) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, register_b: 0x81, flags: 0x00) }

        it 'drops the highest bit into the carry flag' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_b: 0x02, flags: 0x10)
        end
      end

      context 'and it is by SRA B' do
        let(:bus) { FlatBus.new(0xC000 => 0xCB, 0xC001 => 0x28) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, register_b: 0x81, flags: 0x00) }

        it 'drops the lowest bit into the carry flag, and keeps the highest' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_b: 0xC0, flags: 0x10)
        end
      end

      context 'and it is by SRL B' do
        let(:bus) { FlatBus.new(0xC000 => 0xCB, 0xC001 => 0x38) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, register_b: 0x81, flags: 0x00) }

        it 'drops the lowest bit into the carry flag, and turns the highest off' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_b: 0x40, flags: 0x10)
        end
      end
    end

    context 'when SWAP B exchanges the halves of a byte' do
      subject(:cpu) { described_class.new(bus:, registers:) }

      context 'and the byte is zero' do
        let(:bus) { FlatBus.new(0xC000 => 0xCB, 0xC001 => 0x30) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, register_b: 0x00, flags: 0x70) }

        it 'turns the zero flag on alone' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_b: 0x00, flags: 0x80)
        end
      end

      context 'and the byte is not zero' do
        let(:bus) { FlatBus.new(0xC000 => 0xCB, 0xC001 => 0x30) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, register_b: 0x1F, flags: 0xF0) }

        it 'turns every flag off, the carry flag too' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_b: 0xF1, flags: 0x00)
        end
      end
    end

    context 'when BIT 7, B looks at a bit' do
      subject(:cpu) { described_class.new(bus:, registers:) }

      context 'and it is off, with the carry flag off' do
        let(:bus) { FlatBus.new(0xC000 => 0xCB, 0xC001 => 0x78) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, register_b: 0x7F, flags: 0x40) }

        it 'turns the zero and the half-carry flags on, and leaves the byte and the carry flag alone' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_b: 0x7F, flags: 0xA0)
        end
      end

      context 'and it is on, with the carry flag on' do
        let(:bus) { FlatBus.new(0xC000 => 0xCB, 0xC001 => 0x78) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, register_b: 0x80, flags: 0xD0) }

        it 'turns the zero flag off and the half-carry flag on, and leaves the byte and the carry flag alone' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_b: 0x80, flags: 0x30)
        end
      end
    end

    context 'when RES 0, B turns a bit off' do
      subject(:cpu) { described_class.new(bus:, registers:) }

      context 'and every flag was off' do
        let(:bus) { FlatBus.new(0xC000 => 0xCB, 0xC001 => 0x80) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, register_b: 0x01, flags: 0x00) }

        it 'gives zero, and leaves them off' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_b: 0x00, flags: 0x00)
        end
      end

      context 'and every flag was on' do
        let(:bus) { FlatBus.new(0xC000 => 0xCB, 0xC001 => 0x80) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, register_b: 0xFF, flags: 0xF0) }

        it 'leaves the other bits and the flags on' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_b: 0xFE, flags: 0xF0)
        end
      end
    end

    context 'when SET 0, B turns a bit on' do
      subject(:cpu) { described_class.new(bus:, registers:) }

      context 'and every flag was off' do
        let(:bus) { FlatBus.new(0xC000 => 0xCB, 0xC001 => 0xC0) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, register_b: 0x00, flags: 0x00) }

        it 'leaves the other bits and the flags off' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_b: 0x01, flags: 0x00)
        end
      end

      context 'and every flag was on' do
        let(:bus) { FlatBus.new(0xC000 => 0xCB, 0xC001 => 0xC0) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, register_b: 0x01, flags: 0xF0) }

        it 'leaves a bit that was on as it was, and the flags on' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_b: 0x01, flags: 0xF0)
        end
      end
    end

    # The rule of the hot paths (docs/architecture.md). The program is in ROM, so its own writes cannot change it, and it is
    # long enough for every step to run it.
    context 'when a program with every opcode of the $CB table runs on the real bus' do
      subject(:cpu) { described_class.new(bus:, registers: described_class::Registers.new(program_counter: 0x0150)) }

      let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(replaced_bytes: program)) }
      let(:program) do
        (opcodes.flat_map { |opcode| [0xCB, opcode] } * 10)
          .each_with_index
          .to_h { |byte, position| [0x0150 + position, byte] }
      end
      let(:opcodes) { [*0x00..0xFF] }

      it('creates no object') { expect { 1_000.times { cpu.step } }.to allocate_nothing }
    end
  end
end

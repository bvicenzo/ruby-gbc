# frozen_string_literal: true

RSpec.describe Ruby::Gbc::Cpu do
  describe '#step' do
    # What each opcode is: https://gekkio.fi/files/gb-docs/gbctr.pdf, table A.1. What it does: the cases of
    # https://github.com/SingleStepTests/sm83.
    context 'when the opcode is $03, INC BC', test_rom: 'sm83/03.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/03.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/03.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $04, INC B', test_rom: 'sm83/04.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/04.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/04.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $05, DEC B', test_rom: 'sm83/05.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/05.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/05.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $07, RLCA', test_rom: 'sm83/07.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/07.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/07.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $09, ADD HL, BC', test_rom: 'sm83/09.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/09.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/09.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $0B, DEC BC', test_rom: 'sm83/0b.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/0b.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/0b.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $0C, INC C', test_rom: 'sm83/0c.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/0c.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/0c.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $0D, DEC C', test_rom: 'sm83/0d.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/0d.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/0d.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $0F, RRCA', test_rom: 'sm83/0f.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/0f.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/0f.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $13, INC DE', test_rom: 'sm83/13.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/13.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/13.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $14, INC D', test_rom: 'sm83/14.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/14.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/14.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $15, DEC D', test_rom: 'sm83/15.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/15.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/15.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $17, RLA', test_rom: 'sm83/17.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/17.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/17.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $19, ADD HL, DE', test_rom: 'sm83/19.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/19.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/19.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $1B, DEC DE', test_rom: 'sm83/1b.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/1b.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/1b.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $1C, INC E', test_rom: 'sm83/1c.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/1c.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/1c.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $1D, DEC E', test_rom: 'sm83/1d.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/1d.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/1d.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $1F, RRA', test_rom: 'sm83/1f.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/1f.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/1f.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $23, INC HL', test_rom: 'sm83/23.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/23.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/23.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $24, INC H', test_rom: 'sm83/24.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/24.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/24.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $25, DEC H', test_rom: 'sm83/25.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/25.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/25.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $27, DAA', test_rom: 'sm83/27.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/27.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/27.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $29, ADD HL, HL', test_rom: 'sm83/29.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/29.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/29.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $2B, DEC HL', test_rom: 'sm83/2b.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/2b.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/2b.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $2C, INC L', test_rom: 'sm83/2c.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/2c.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/2c.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $2D, DEC L', test_rom: 'sm83/2d.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/2d.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/2d.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $2F, CPL', test_rom: 'sm83/2f.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/2f.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/2f.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $33, INC SP', test_rom: 'sm83/33.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/33.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/33.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $34, INC (HL)', test_rom: 'sm83/34.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/34.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/34.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $35, DEC (HL)', test_rom: 'sm83/35.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/35.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/35.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $37, SCF', test_rom: 'sm83/37.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/37.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/37.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $39, ADD HL, SP', test_rom: 'sm83/39.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/39.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/39.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $3B, DEC SP', test_rom: 'sm83/3b.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/3b.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/3b.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $3C, INC A', test_rom: 'sm83/3c.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/3c.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/3c.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $3D, DEC A', test_rom: 'sm83/3d.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/3d.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/3d.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $3F, CCF', test_rom: 'sm83/3f.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/3f.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/3f.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $80, ADD B', test_rom: 'sm83/80.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/80.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/80.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $81, ADD C', test_rom: 'sm83/81.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/81.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/81.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $82, ADD D', test_rom: 'sm83/82.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/82.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/82.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $83, ADD E', test_rom: 'sm83/83.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/83.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/83.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $84, ADD H', test_rom: 'sm83/84.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/84.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/84.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $85, ADD L', test_rom: 'sm83/85.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/85.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/85.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $86, ADD (HL)', test_rom: 'sm83/86.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/86.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/86.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $87, ADD A', test_rom: 'sm83/87.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/87.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/87.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $88, ADC B', test_rom: 'sm83/88.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/88.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/88.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $89, ADC C', test_rom: 'sm83/89.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/89.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/89.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $8A, ADC D', test_rom: 'sm83/8a.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/8a.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/8a.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $8B, ADC E', test_rom: 'sm83/8b.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/8b.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/8b.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $8C, ADC H', test_rom: 'sm83/8c.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/8c.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/8c.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $8D, ADC L', test_rom: 'sm83/8d.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/8d.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/8d.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $8E, ADC (HL)', test_rom: 'sm83/8e.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/8e.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/8e.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $8F, ADC A', test_rom: 'sm83/8f.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/8f.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/8f.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $90, SUB B', test_rom: 'sm83/90.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/90.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/90.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $91, SUB C', test_rom: 'sm83/91.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/91.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/91.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $92, SUB D', test_rom: 'sm83/92.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/92.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/92.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $93, SUB E', test_rom: 'sm83/93.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/93.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/93.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $94, SUB H', test_rom: 'sm83/94.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/94.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/94.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $95, SUB L', test_rom: 'sm83/95.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/95.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/95.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $96, SUB (HL)', test_rom: 'sm83/96.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/96.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/96.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $97, SUB A', test_rom: 'sm83/97.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/97.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/97.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $98, SBC B', test_rom: 'sm83/98.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/98.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/98.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $99, SBC C', test_rom: 'sm83/99.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/99.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/99.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $9A, SBC D', test_rom: 'sm83/9a.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/9a.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/9a.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $9B, SBC E', test_rom: 'sm83/9b.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/9b.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/9b.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $9C, SBC H', test_rom: 'sm83/9c.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/9c.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/9c.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $9D, SBC L', test_rom: 'sm83/9d.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/9d.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/9d.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $9E, SBC (HL)', test_rom: 'sm83/9e.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/9e.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/9e.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $9F, SBC A', test_rom: 'sm83/9f.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/9f.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/9f.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $A0, AND B', test_rom: 'sm83/a0.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/a0.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/a0.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $A1, AND C', test_rom: 'sm83/a1.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/a1.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/a1.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $A2, AND D', test_rom: 'sm83/a2.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/a2.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/a2.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $A3, AND E', test_rom: 'sm83/a3.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/a3.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/a3.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $A4, AND H', test_rom: 'sm83/a4.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/a4.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/a4.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $A5, AND L', test_rom: 'sm83/a5.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/a5.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/a5.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $A6, AND (HL)', test_rom: 'sm83/a6.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/a6.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/a6.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $A7, AND A', test_rom: 'sm83/a7.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/a7.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/a7.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $A8, XOR B', test_rom: 'sm83/a8.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/a8.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/a8.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $A9, XOR C', test_rom: 'sm83/a9.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/a9.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/a9.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $AA, XOR D', test_rom: 'sm83/aa.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/aa.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/aa.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $AB, XOR E', test_rom: 'sm83/ab.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/ab.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/ab.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $AC, XOR H', test_rom: 'sm83/ac.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/ac.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/ac.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $AD, XOR L', test_rom: 'sm83/ad.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/ad.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/ad.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $AE, XOR (HL)', test_rom: 'sm83/ae.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/ae.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/ae.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $AF, XOR A', test_rom: 'sm83/af.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/af.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/af.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $B0, OR B', test_rom: 'sm83/b0.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/b0.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/b0.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $B1, OR C', test_rom: 'sm83/b1.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/b1.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/b1.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $B2, OR D', test_rom: 'sm83/b2.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/b2.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/b2.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $B3, OR E', test_rom: 'sm83/b3.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/b3.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/b3.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $B4, OR H', test_rom: 'sm83/b4.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/b4.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/b4.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $B5, OR L', test_rom: 'sm83/b5.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/b5.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/b5.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $B6, OR (HL)', test_rom: 'sm83/b6.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/b6.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/b6.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $B7, OR A', test_rom: 'sm83/b7.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/b7.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/b7.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $B8, CP B', test_rom: 'sm83/b8.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/b8.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/b8.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $B9, CP C', test_rom: 'sm83/b9.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/b9.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/b9.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $BA, CP D', test_rom: 'sm83/ba.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/ba.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/ba.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $BB, CP E', test_rom: 'sm83/bb.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/bb.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/bb.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $BC, CP H', test_rom: 'sm83/bc.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/bc.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/bc.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $BD, CP L', test_rom: 'sm83/bd.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/bd.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/bd.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $BE, CP (HL)', test_rom: 'sm83/be.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/be.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/be.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $BF, CP A', test_rom: 'sm83/bf.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/bf.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/bf.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $C6, ADD n', test_rom: 'sm83/c6.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/c6.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/c6.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $CE, ADC n', test_rom: 'sm83/ce.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/ce.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/ce.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $D6, SUB n', test_rom: 'sm83/d6.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/d6.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/d6.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $DE, SBC n', test_rom: 'sm83/de.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/de.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/de.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $E6, AND n', test_rom: 'sm83/e6.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/e6.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/e6.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $E8, ADD SP, e', test_rom: 'sm83/e8.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/e8.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/e8.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $EE, XOR n', test_rom: 'sm83/ee.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/ee.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/ee.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $F6, OR n', test_rom: 'sm83/f6.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/f6.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/f6.json'))).to agree_with_the_cpu }
    end

    context 'when the opcode is $FE, CP n', test_rom: 'sm83/fe.json' do
      it('agrees with 20 cases') { expect(Sm83Cases.sample(test_rom_path('sm83/fe.json'))).to agree_with_the_cpu }

      it('agrees with all cases', :slow) { expect(Sm83Cases.load(test_rom_path('sm83/fe.json'))).to agree_with_the_cpu }
    end

    # The flags of every trap below: https://rgbds.gbdev.io/docs/gbz80.7.
    context 'when ADD B finds the carry flag on' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0xC000 => 0x80), registers:) }

      let(:registers) do
        described_class::Registers.new(program_counter: 0xC000, accumulator: 0x0E, register_b: 0x01, flags: 0x10)
      end

      it 'does not add it, and turns it off' do
        cpu.step

        expect(cpu.registers).to have_attributes(accumulator: 0x0F, flags: 0x00)
      end
    end

    context 'when ADC B finds the carry flag on' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0xC000 => 0x88), registers:) }

      context 'and no bit carries' do
        let(:registers) do
          described_class::Registers.new(program_counter: 0xC000, accumulator: 0x0D, register_b: 0x01, flags: 0x10)
        end

        it 'adds it, and turns every flag off' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0x0F, flags: 0x00)
        end
      end

      context 'and only bit 3 carries, because of it' do
        let(:registers) do
          described_class::Registers.new(program_counter: 0xC000, accumulator: 0x0E, register_b: 0x01, flags: 0x10)
        end

        it 'turns the half-carry flag on alone' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0x10, flags: 0x20)
        end
      end

      context 'and bits 3 and 7 carry, because of it' do
        let(:registers) do
          described_class::Registers.new(program_counter: 0xC000, accumulator: 0xFE, register_b: 0x01, flags: 0x10)
        end

        it 'turns the zero, the half-carry and the carry flags on' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0x00, flags: 0xB0)
        end
      end

      context 'and the operand is $FF' do
        let(:registers) do
          described_class::Registers.new(program_counter: 0xC000, accumulator: 0x12, register_b: 0xFF, flags: 0x10)
        end

        it 'leaves A as it was, and still turns the half-carry and the carry flags on' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0x12, flags: 0x30)
        end
      end
    end

    context 'when SUB B finds the carry flag on' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0xC000 => 0x90), registers:) }

      let(:registers) do
        described_class::Registers.new(program_counter: 0xC000, accumulator: 0x11, register_b: 0x01, flags: 0x10)
      end

      it 'does not subtract it, and turns it off' do
        cpu.step

        expect(cpu.registers).to have_attributes(accumulator: 0x10, flags: 0x40)
      end
    end

    context 'when SBC B finds the carry flag on' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0xC000 => 0x98), registers:) }

      context 'and nothing is borrowed' do
        let(:registers) do
          described_class::Registers.new(program_counter: 0xC000, accumulator: 0x12, register_b: 0x01, flags: 0x10)
        end

        it 'subtracts it, and turns the subtraction flag on alone' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0x10, flags: 0x40)
        end
      end

      context 'and only bit 4 is borrowed from, because of it' do
        let(:registers) do
          described_class::Registers.new(program_counter: 0xC000, accumulator: 0x11, register_b: 0x01, flags: 0x10)
        end

        it 'turns the subtraction and the half-carry flags on' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0x0F, flags: 0x60)
        end
      end

      context 'and A is equal to the operand' do
        let(:registers) do
          described_class::Registers.new(program_counter: 0xC000, accumulator: 0x11, register_b: 0x11, flags: 0x10)
        end

        it 'gives $FF, and turns the subtraction, the half-carry and the carry flags on' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0xFF, flags: 0x70)
        end
      end

      context 'and the operand is $FF' do
        let(:registers) do
          described_class::Registers.new(program_counter: 0xC000, accumulator: 0x12, register_b: 0xFF, flags: 0x10)
        end

        it 'leaves A as it was, and still turns the half-carry and the carry flags on' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0x12, flags: 0x70)
        end
      end
    end

    context 'when CP B compares A' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0xC000 => 0xB8), registers:) }

      context 'and it is below the operand' do
        let(:registers) do
          described_class::Registers.new(program_counter: 0xC000, accumulator: 0x11, register_b: 0x12, flags: 0x00)
        end

        it 'turns the carry flag on, and leaves A alone' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0x11, flags: 0x70)
        end
      end

      context 'and it is equal to the operand' do
        let(:registers) do
          described_class::Registers.new(program_counter: 0xC000, accumulator: 0x12, register_b: 0x12, flags: 0x00)
        end

        it 'turns the zero flag on, and leaves A alone' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0x12, flags: 0xC0)
        end
      end

      context 'and it is above the operand' do
        let(:registers) do
          described_class::Registers.new(program_counter: 0xC000, accumulator: 0x13, register_b: 0x12, flags: 0x00)
        end

        it 'turns the subtraction flag on alone, and leaves A alone' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0x13, flags: 0x40)
        end
      end
    end

    context 'when INC B goes past $FF' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0xC000 => 0x04), registers:) }

      context 'and the carry flag was off' do
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, register_b: 0xFF, flags: 0x00) }

        it 'gives zero, and leaves the carry flag off' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_b: 0x00, flags: 0xA0)
        end
      end

      context 'and the carry flag was on' do
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, register_b: 0xFF, flags: 0x10) }

        it 'gives zero, and leaves the carry flag on' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_b: 0x00, flags: 0xB0)
        end
      end
    end

    context 'when DEC B goes below $00' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0xC000 => 0x05), registers:) }

      context 'and the carry flag was off' do
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, register_b: 0x00, flags: 0x00) }

        it 'gives $FF, and leaves the carry flag off' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_b: 0xFF, flags: 0x60)
        end
      end

      context 'and the carry flag was on' do
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, register_b: 0x00, flags: 0x10) }

        it 'gives $FF, and leaves the carry flag on' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_b: 0xFF, flags: 0x70)
        end
      end
    end

    # The value in A is the sum of two numbers of two decimal digits, one digit in each half of the byte.
    context 'when DAA corrects an addition' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0xC000 => 0x27), registers:) }

      context 'and both digits are right' do
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, accumulator: 0x99, flags: 0x00) }

        it 'leaves A as it was' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0x99, flags: 0x00)
        end
      end

      context 'and the low digit is above 9' do
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, accumulator: 0x0A, flags: 0x00) }

        it 'adds $06' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0x10, flags: 0x00)
        end
      end

      context 'and the half-carry flag is on' do
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, accumulator: 0x12, flags: 0x20) }

        it 'adds $06, and turns the half-carry flag off' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0x18, flags: 0x00)
        end
      end

      context 'and the high digit is above 9' do
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, accumulator: 0xA0, flags: 0x00) }

        it 'adds $60, and turns the zero and the carry flags on' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0x00, flags: 0x90)
        end
      end

      context 'and only the correction of the low digit takes the high one above 9' do
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, accumulator: 0x9A, flags: 0x00) }

        it 'adds $66, and turns the zero and the carry flags on' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0x00, flags: 0x90)
        end
      end

      context 'and the carry flag is on' do
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, accumulator: 0x20, flags: 0x10) }

        it 'adds $60, and leaves the carry flag on' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0x80, flags: 0x10)
        end
      end
    end

    # After a subtraction only the flags count. From the second example on, the values
    # are those of 10 - 1, of 0 - 10, and of 0 - 99 - 1, where the last 1 is the carry of SBC.
    context 'when DAA corrects a subtraction' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0xC000 => 0x27), registers:) }

      # Two decimal numbers cannot give this.
      context 'and nothing was borrowed' do
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, accumulator: 0xAA, flags: 0x40) }

        it 'leaves A as it was, even with digits above 9' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0xAA, flags: 0x40)
        end
      end

      context 'and the half-carry flag is on' do
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, accumulator: 0x0F, flags: 0x60) }

        it 'subtracts $06, and turns the half-carry flag off' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0x09, flags: 0x40)
        end
      end

      context 'and the carry flag is on' do
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, accumulator: 0xF0, flags: 0x50) }

        it 'subtracts $60, and leaves the carry flag on' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0x90, flags: 0x50)
        end
      end

      context 'and both are on' do
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, accumulator: 0x66, flags: 0x70) }

        it 'subtracts $66, turns the zero flag on, and leaves the carry flag on' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0x00, flags: 0xD0)
        end
      end
    end

    context 'when CPL flips the bits of A' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0xC000 => 0x2F), registers:) }

      context 'and the zero and the carry flags were off' do
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, accumulator: 0xFF, flags: 0x00) }

        it 'leaves them off, even with a result of zero, and turns the other two on' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0x00, flags: 0x60)
        end
      end

      context 'and the zero and the carry flags were on' do
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, accumulator: 0x35, flags: 0x90) }

        it 'leaves them on, and turns the other two on' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0xCA, flags: 0xF0)
        end
      end
    end

    context 'when SCF turns the carry flag on' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0xC000 => 0x37), registers:) }

      context 'and the zero flag was off' do
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, flags: 0x60) }

        it 'leaves the zero flag off, and turns the other two off' do
          cpu.step

          expect(cpu.registers.flags).to eq(0x10)
        end
      end

      context 'and the zero flag was on' do
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, flags: 0xE0) }

        it 'leaves the zero flag on, and turns the other two off' do
          cpu.step

          expect(cpu.registers.flags).to eq(0x90)
        end
      end
    end

    context 'when CCF inverts the carry flag' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0xC000 => 0x3F), registers:) }

      context 'and it was off' do
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, flags: 0xE0) }

        it 'turns it on, and leaves the zero flag as it was' do
          cpu.step

          expect(cpu.registers.flags).to eq(0x90)
        end
      end

      context 'and it was on' do
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, flags: 0x70) }

        it 'turns it off, and leaves the zero flag as it was' do
          cpu.step

          expect(cpu.registers.flags).to eq(0x00)
        end
      end
    end

    context 'when INC BC goes past $FFFF' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0xC000 => 0x03), registers:) }

      context 'and every flag was off' do
        let(:registers) do
          described_class::Registers.new(program_counter: 0xC000, register_b: 0xFF, register_c: 0xFF, flags: 0x00)
        end

        it 'gives zero, and leaves them off' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_b: 0x00, register_c: 0x00, flags: 0x00)
        end
      end

      context 'and every flag was on' do
        let(:registers) do
          described_class::Registers.new(program_counter: 0xC000, register_b: 0xFF, register_c: 0xFF, flags: 0xF0)
        end

        it 'gives zero, and leaves them on' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_b: 0x00, register_c: 0x00, flags: 0xF0)
        end
      end
    end

    context 'when DEC BC goes below $0000' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0xC000 => 0x0B), registers:) }

      context 'and every flag was off' do
        let(:registers) do
          described_class::Registers.new(program_counter: 0xC000, register_b: 0x00, register_c: 0x00, flags: 0x00)
        end

        it 'gives $FFFF, and leaves them off' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_b: 0xFF, register_c: 0xFF, flags: 0x00)
        end
      end

      context 'and every flag was on' do
        let(:registers) do
          described_class::Registers.new(program_counter: 0xC000, register_b: 0x00, register_c: 0x00, flags: 0xF0)
        end

        it 'gives $FFFF, and leaves them on' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_b: 0xFF, register_c: 0xFF, flags: 0xF0)
        end
      end
    end

    # The half-carry is the carry out of bit 11, and the carry that out of bit 15.
    context 'when ADD HL, BC adds' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0xC000 => 0x09), registers:) }

      context 'and only bits 3 and 7 carry' do
        let(:registers) do
          described_class::Registers.new(
            program_counter: 0xC000,
            register_h: 0x01,
            register_l: 0xFF,
            register_b: 0x00,
            register_c: 0x01,
            flags: 0x70
          )
        end

        it 'turns the subtraction, the half-carry and the carry flags off' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_h: 0x02, register_l: 0x00, flags: 0x00)
        end
      end

      context 'and bit 11 carries' do
        let(:registers) do
          described_class::Registers.new(
            program_counter: 0xC000,
            register_h: 0x0F,
            register_l: 0xFF,
            register_b: 0x00,
            register_c: 0x01,
            flags: 0x00
          )
        end

        it 'turns the half-carry flag on alone' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_h: 0x10, register_l: 0x00, flags: 0x20)
        end
      end

      context 'and bit 15 carries, with a result of zero' do
        let(:registers) do
          described_class::Registers.new(
            program_counter: 0xC000,
            register_h: 0x80,
            register_l: 0x00,
            register_b: 0x80,
            register_c: 0x00,
            flags: 0x00
          )
        end

        it 'turns the carry flag on, and leaves the zero flag off' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_h: 0x00, register_l: 0x00, flags: 0x10)
        end
      end

      context 'and the zero flag was on' do
        let(:registers) do
          described_class::Registers.new(
            program_counter: 0xC000,
            register_h: 0x12,
            register_l: 0x34,
            register_b: 0x00,
            register_c: 0x01,
            flags: 0x80
          )
        end

        it 'leaves it on, even with another result' do
          cpu.step

          expect(cpu.registers).to have_attributes(register_h: 0x12, register_l: 0x35, flags: 0x80)
        end
      end
    end

    # The half-carry and the carry come from the low byte of the stack pointer plus the operand, as if both had no sign:
    # https://gekkio.fi/files/gb-docs/gbctr.pdf, 7.5, "ADD SP, e".
    context 'when ADD SP, e adds to the stack pointer' do
      subject(:cpu) { described_class.new(bus:, registers:) }

      context 'and only bit 3 carries' do
        let(:bus) { FlatBus.new(0xC000 => 0xE8, 0xC001 => 0x01) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, stack_pointer: 0xC00F, flags: 0xD0) }

        it 'turns the half-carry flag on alone' do
          cpu.step

          expect(cpu.registers).to have_attributes(stack_pointer: 0xC010, flags: 0x20)
        end
      end

      context 'and only bit 7 carries' do
        let(:bus) { FlatBus.new(0xC000 => 0xE8, 0xC001 => 0x10) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, stack_pointer: 0xC0F0, flags: 0xE0) }

        it 'turns the carry flag on alone' do
          cpu.step

          expect(cpu.registers).to have_attributes(stack_pointer: 0xC100, flags: 0x10)
        end
      end

      context 'and the operand is negative, with no carry' do
        let(:bus) { FlatBus.new(0xC000 => 0xE8, 0xC001 => 0xFF) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, stack_pointer: 0xC000, flags: 0xF0) }

        it 'subtracts, and turns every flag off' do
          cpu.step

          expect(cpu.registers).to have_attributes(stack_pointer: 0xBFFF, flags: 0x00)
        end
      end

      context 'and the result is zero' do
        let(:bus) { FlatBus.new(0xC000 => 0xE8, 0xC001 => 0x01) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, stack_pointer: 0xFFFF, flags: 0x80) }

        it 'turns the zero flag off' do
          cpu.step

          expect(cpu.registers).to have_attributes(stack_pointer: 0x0000, flags: 0x30)
        end
      end
    end

    # The same rotates in the $CB table turn the zero flag on (cpu_prefixed_opcodes_spec.rb).
    context 'when a rotate of A gives zero' do
      subject(:cpu) { described_class.new(bus:, registers:) }

      context 'and it is RLCA' do
        let(:bus) { FlatBus.new(0xC000 => 0x07) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, accumulator: 0x00, flags: 0xF0) }

        it 'turns every flag off, the zero flag too' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0x00, flags: 0x00)
        end
      end

      context 'and it is RRCA' do
        let(:bus) { FlatBus.new(0xC000 => 0x0F) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, accumulator: 0x00, flags: 0xF0) }

        it 'turns every flag off, the zero flag too' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0x00, flags: 0x00)
        end
      end

      context 'and it is RLA' do
        let(:bus) { FlatBus.new(0xC000 => 0x17) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, accumulator: 0x80, flags: 0xE0) }

        it 'turns the carry flag on alone' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0x00, flags: 0x10)
        end
      end

      context 'and it is RRA' do
        let(:bus) { FlatBus.new(0xC000 => 0x1F) }
        let(:registers) { described_class::Registers.new(program_counter: 0xC000, accumulator: 0x01, flags: 0xE0) }

        it 'turns the carry flag on alone' do
          cpu.step

          expect(cpu.registers).to have_attributes(accumulator: 0x00, flags: 0x10)
        end
      end
    end

    # The rule of the hot paths (docs/architecture.md). Each opcode is followed by a zero, which is its operand or a
    # NOP. The program is in ROM, so its own writes cannot change it, and it has 2000 instructions, because the matcher
    # takes the 1000 steps twice.
    context 'when a program with every arithmetic instruction runs on the real bus' do
      subject(:cpu) { described_class.new(bus:, registers: described_class::Registers.new(program_counter: 0x0150)) }

      let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.with_program(instructions, length: 2_000)) }
      let(:instructions) { opcodes.map { |opcode| [opcode, 0x00] } }
      let(:opcodes) do
        [
          *(0x03..0x3B).step(0x08), # INC and DEC of pairs
          *(0x04..0x3C).step(0x08), # INC
          *(0x05..0x3D).step(0x08), # DEC
          *(0x07..0x1F).step(0x08), # rotates of A
          *(0x09..0x39).step(0x10), # ADD to HL
          0x27, # DAA
          0x2F, # CPL
          0x37, # SCF
          0x3F, # CCF
          *0x80..0x9F, # ADD, ADC, SUB and SBC
          *0xA0..0xB7, # AND, XOR and OR
          *0xB8..0xBF, # CP
          *(0xC6..0xDE).step(0x08), # ADD, ADC, SUB and SBC with an operand
          *(0xE6..0xF6).step(0x08), # AND, XOR and OR with an operand
          0xE8, # ADD SP, e
          0xFE # CP with an operand
        ]
      end

      it('creates no object') { expect { 1_000.times { cpu.step } }.to allocate_nothing }
    end
  end
end

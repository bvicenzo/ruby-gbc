# frozen_string_literal: true

# The test ROMs that the console passes. docs/test-roms.md has what each suite checks, and the ROMs that wait for a plan.
RSpec.describe Ruby::Gbc::Console do
  describe '#step' do
    context 'when it runs the ROM bits/reg_f of Mooneye', test_rom: 'mooneye-test-suite/acceptance/bits/reg_f.gb' do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/bits/reg_f.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM bits/unused_hwio-GS of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/bits/unused_hwio-GS.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/bits/unused_hwio-GS.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM boot_regs-dmgABC of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/boot_regs-dmgABC.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/boot_regs-dmgABC.gb')) }

      it { expect(run.result).to be_passed }
    end

    context 'when it runs the ROM ei_sequence of Mooneye', test_rom: 'mooneye-test-suite/acceptance/ei_sequence.gb' do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/ei_sequence.gb')) }

      it { expect(run.result).to be_passed }
    end

    context 'when it runs the ROM ei_timing of Mooneye', test_rom: 'mooneye-test-suite/acceptance/ei_timing.gb' do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/ei_timing.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM if_ie_registers of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/if_ie_registers.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/if_ie_registers.gb')) }

      it { expect(run.result).to be_passed }
    end

    context 'when it runs the ROM instr/daa of Mooneye', test_rom: 'mooneye-test-suite/acceptance/instr/daa.gb' do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/instr/daa.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM interrupts/ie_push of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/interrupts/ie_push.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/interrupts/ie_push.gb')) }

      it { expect(run.result).to be_passed }
    end

    context 'when it runs the ROM rapid_di_ei of Mooneye', test_rom: 'mooneye-test-suite/acceptance/rapid_di_ei.gb' do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/rapid_di_ei.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM reti_intr_timing of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/reti_intr_timing.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/reti_intr_timing.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM 01-special of Blargg',
      :slow,
      test_rom: 'blargg/cpu_instrs/individual/01-special.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/cpu_instrs/individual/01-special.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM 03-op sp,hl of Blargg',
      :slow,
      test_rom: 'blargg/cpu_instrs/individual/03-op sp,hl.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/cpu_instrs/individual/03-op sp,hl.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM 04-op r,imm of Blargg',
      :slow,
      test_rom: 'blargg/cpu_instrs/individual/04-op r,imm.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/cpu_instrs/individual/04-op r,imm.gb')) }

      it { expect(run.result).to be_passed }
    end

    context 'when it runs the ROM 05-op rp of Blargg', :slow, test_rom: 'blargg/cpu_instrs/individual/05-op rp.gb' do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/cpu_instrs/individual/05-op rp.gb')) }

      it { expect(run.result).to be_passed }
    end

    context 'when it runs the ROM 06-ld r,r of Blargg', :slow, test_rom: 'blargg/cpu_instrs/individual/06-ld r,r.gb' do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/cpu_instrs/individual/06-ld r,r.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM 07-jr,jp,call,ret,rst of Blargg',
      :slow,
      test_rom: 'blargg/cpu_instrs/individual/07-jr,jp,call,ret,rst.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/cpu_instrs/individual/07-jr,jp,call,ret,rst.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM 08-misc instrs of Blargg',
      :slow,
      test_rom: 'blargg/cpu_instrs/individual/08-misc instrs.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/cpu_instrs/individual/08-misc instrs.gb')) }

      it { expect(run.result).to be_passed }
    end

    context 'when it runs the ROM 09-op r,r of Blargg', :slow, test_rom: 'blargg/cpu_instrs/individual/09-op r,r.gb' do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/cpu_instrs/individual/09-op r,r.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM 10-bit ops of Blargg',
      :slow,
      test_rom: 'blargg/cpu_instrs/individual/10-bit ops.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/cpu_instrs/individual/10-bit ops.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM 11-op a,(hl) of Blargg',
      :slow,
      test_rom: 'blargg/cpu_instrs/individual/11-op a,(hl).gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/cpu_instrs/individual/11-op a,(hl).gb')) }

      it { expect(run.result).to be_passed }
    end
  end
end

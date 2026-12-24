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
      'when it runs the ROM boot_div-dmgABCmgb of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/boot_div-dmgABCmgb.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/boot_div-dmgABCmgb.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM boot_regs-dmgABC of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/boot_regs-dmgABC.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/boot_regs-dmgABC.gb')) }

      it { expect(run.result).to be_passed }
    end

    context 'when it runs the ROM div_timing of Mooneye', test_rom: 'mooneye-test-suite/acceptance/div_timing.gb' do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/div_timing.gb')) }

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
      'when it runs the ROM halt_ime1_timing of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/halt_ime1_timing.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/halt_ime1_timing.gb')) }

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

    context 'when it runs the ROM intr_timing of Mooneye', test_rom: 'mooneye-test-suite/acceptance/intr_timing.gb' do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/intr_timing.gb')) }

      it { expect(run.result).to be_passed }
    end

    context 'when it runs the ROM pop_timing of Mooneye', test_rom: 'mooneye-test-suite/acceptance/pop_timing.gb' do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/pop_timing.gb')) }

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
      'when it runs the ROM serial/boot_sclk_align-dmgABCmgb of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/serial/boot_sclk_align-dmgABCmgb.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/serial/boot_sclk_align-dmgABCmgb.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM timer/div_write of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/timer/div_write.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/timer/div_write.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM timer/rapid_toggle of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/timer/rapid_toggle.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/timer/rapid_toggle.gb')) }

      it { expect(run.result).to be_passed }
    end

    context 'when it runs the ROM timer/tim00 of Mooneye', test_rom: 'mooneye-test-suite/acceptance/timer/tim00.gb' do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/timer/tim00.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM timer/tim00_div_trigger of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/timer/tim00_div_trigger.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/timer/tim00_div_trigger.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    context 'when it runs the ROM timer/tim01 of Mooneye', test_rom: 'mooneye-test-suite/acceptance/timer/tim01.gb' do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/timer/tim01.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM timer/tim01_div_trigger of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/timer/tim01_div_trigger.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/timer/tim01_div_trigger.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    context 'when it runs the ROM timer/tim10 of Mooneye', test_rom: 'mooneye-test-suite/acceptance/timer/tim10.gb' do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/timer/tim10.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM timer/tim10_div_trigger of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/timer/tim10_div_trigger.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/timer/tim10_div_trigger.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    context 'when it runs the ROM timer/tim11 of Mooneye', test_rom: 'mooneye-test-suite/acceptance/timer/tim11.gb' do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/timer/tim11.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM timer/tim11_div_trigger of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/timer/tim11_div_trigger.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/timer/tim11_div_trigger.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM timer/tima_reload of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/timer/tima_reload.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/timer/tima_reload.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM timer/tima_write_reloading of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/timer/tima_write_reloading.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/timer/tima_write_reloading.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM timer/tma_write_reloading of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/timer/tma_write_reloading.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/timer/tma_write_reloading.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM mbc1/bits_bank1 of Mooneye',
      test_rom: 'mooneye-test-suite/emulator-only/mbc1/bits_bank1.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/emulator-only/mbc1/bits_bank1.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM mbc1/bits_bank2 of Mooneye',
      test_rom: 'mooneye-test-suite/emulator-only/mbc1/bits_bank2.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/emulator-only/mbc1/bits_bank2.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM mbc1/bits_mode of Mooneye',
      test_rom: 'mooneye-test-suite/emulator-only/mbc1/bits_mode.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/emulator-only/mbc1/bits_mode.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM mbc1/bits_ramg of Mooneye',
      test_rom: 'mooneye-test-suite/emulator-only/mbc1/bits_ramg.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/emulator-only/mbc1/bits_ramg.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM mbc1/multicart_rom_8Mb of Mooneye',
      test_rom: 'mooneye-test-suite/emulator-only/mbc1/multicart_rom_8Mb.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/emulator-only/mbc1/multicart_rom_8Mb.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM mbc1/ram_256kb of Mooneye',
      test_rom: 'mooneye-test-suite/emulator-only/mbc1/ram_256kb.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/emulator-only/mbc1/ram_256kb.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM mbc1/ram_64kb of Mooneye',
      test_rom: 'mooneye-test-suite/emulator-only/mbc1/ram_64kb.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/emulator-only/mbc1/ram_64kb.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM mbc1/rom_16Mb of Mooneye',
      test_rom: 'mooneye-test-suite/emulator-only/mbc1/rom_16Mb.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/emulator-only/mbc1/rom_16Mb.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM mbc1/rom_1Mb of Mooneye',
      test_rom: 'mooneye-test-suite/emulator-only/mbc1/rom_1Mb.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/emulator-only/mbc1/rom_1Mb.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM mbc1/rom_2Mb of Mooneye',
      test_rom: 'mooneye-test-suite/emulator-only/mbc1/rom_2Mb.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/emulator-only/mbc1/rom_2Mb.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM mbc1/rom_4Mb of Mooneye',
      test_rom: 'mooneye-test-suite/emulator-only/mbc1/rom_4Mb.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/emulator-only/mbc1/rom_4Mb.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM mbc1/rom_512kb of Mooneye',
      test_rom: 'mooneye-test-suite/emulator-only/mbc1/rom_512kb.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/emulator-only/mbc1/rom_512kb.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM mbc1/rom_8Mb of Mooneye',
      test_rom: 'mooneye-test-suite/emulator-only/mbc1/rom_8Mb.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/emulator-only/mbc1/rom_8Mb.gb')) }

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
      'when it runs the ROM 02-interrupts of Blargg',
      :slow,
      test_rom: 'blargg/cpu_instrs/individual/02-interrupts.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/cpu_instrs/individual/02-interrupts.gb')) }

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

    context 'when it runs the ROM instr_timing of Blargg', :slow, test_rom: 'blargg/instr_timing/instr_timing.gb' do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/instr_timing/instr_timing.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM mem_timing 01-read_timing of Blargg',
      :slow,
      test_rom: 'blargg/mem_timing/individual/01-read_timing.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/mem_timing/individual/01-read_timing.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM mem_timing 02-write_timing of Blargg',
      :slow,
      test_rom: 'blargg/mem_timing/individual/02-write_timing.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/mem_timing/individual/02-write_timing.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM mem_timing 03-modify_timing of Blargg',
      :slow,
      test_rom: 'blargg/mem_timing/individual/03-modify_timing.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/mem_timing/individual/03-modify_timing.gb')) }

      it { expect(run.result).to be_passed }
    end

    context 'when it runs the ROM cpu_instrs of Blargg', :slow, test_rom: 'blargg/cpu_instrs/cpu_instrs.gb' do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/cpu_instrs/cpu_instrs.gb')) }

      it { expect(run.result).to be_passed }
    end

    context 'when it runs the ROM mem_timing of Blargg', :slow, test_rom: 'blargg/mem_timing/mem_timing.gb' do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/mem_timing/mem_timing.gb')) }

      it { expect(run.result).to be_passed }
    end
  end
end

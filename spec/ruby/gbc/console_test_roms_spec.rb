# frozen_string_literal: true

# The test ROMs that the console passes. docs/test-roms.md has what each suite checks, and the ROMs that wait for a
# plan.
RSpec.describe Ruby::Gbc::Console do
  describe '#step' do
    context 'when it runs the ROM bits/reg_f of Mooneye', test_rom: 'mooneye-test-suite/acceptance/bits/reg_f.gb' do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/bits/reg_f.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM boot_hwio-dmgABCmgb of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/boot_hwio-dmgABCmgb.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/boot_hwio-dmgABCmgb.gb'))
      end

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

    context(
      'when it runs the ROM boot_div-cgbABCDE of Mooneye on the Color',
      test_rom: 'mooneye-test-suite/misc/boot_div-cgbABCDE.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/misc/boot_div-cgbABCDE.gb'), model_name: 'cgb')
      end

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM boot_regs-cgb of Mooneye on the Color',
      test_rom: 'mooneye-test-suite/misc/boot_regs-cgb.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/misc/boot_regs-cgb.gb'), model_name: 'cgb')
      end

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM bits/unused_hwio-C of Mooneye on the Color',
      test_rom: 'mooneye-test-suite/misc/bits/unused_hwio-C.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/misc/bits/unused_hwio-C.gb'), model_name: 'cgb')
      end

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

    context 'when it runs the ROM di_timing-GS of Mooneye', test_rom: 'mooneye-test-suite/acceptance/di_timing-GS.gb' do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/di_timing-GS.gb')) }

      it { expect(run.result).to be_passed }
    end

    context 'when it runs the ROM halt_ime0_ei of Mooneye', test_rom: 'mooneye-test-suite/acceptance/halt_ime0_ei.gb' do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/halt_ime0_ei.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM halt_ime0_nointr_timing of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/halt_ime0_nointr_timing.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/halt_ime0_nointr_timing.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM halt_ime1_timing2-GS of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/halt_ime1_timing2-GS.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/halt_ime1_timing2-GS.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM ppu/intr_1_2_timing-GS of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/ppu/intr_1_2_timing-GS.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/ppu/intr_1_2_timing-GS.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM ppu/intr_2_0_timing of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/ppu/intr_2_0_timing.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/ppu/intr_2_0_timing.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM ppu/intr_2_mode0_timing of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/ppu/intr_2_mode0_timing.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/ppu/intr_2_mode0_timing.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM ppu/intr_2_mode3_timing of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/ppu/intr_2_mode3_timing.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/ppu/intr_2_mode3_timing.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM ppu/intr_2_oam_ok_timing of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/ppu/intr_2_oam_ok_timing.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/ppu/intr_2_oam_ok_timing.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM ppu/lcdon_timing-GS of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/ppu/lcdon_timing-GS.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/ppu/lcdon_timing-GS.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM ppu/lcdon_write_timing-GS of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/ppu/lcdon_write_timing-GS.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/ppu/lcdon_write_timing-GS.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM ppu/stat_irq_blocking of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/ppu/stat_irq_blocking.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/ppu/stat_irq_blocking.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM ppu/stat_lyc_onoff of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/ppu/stat_lyc_onoff.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/ppu/stat_lyc_onoff.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM ppu/vblank_stat_intr-GS of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/ppu/vblank_stat_intr-GS.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/ppu/vblank_stat_intr-GS.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROMs of Mooneye about the MBC5',
      test_rom: 'mooneye-test-suite/emulator-only/mbc5/rom_512kb.gb'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new('mooneye-test-suite/emulator-only/mbc5/*.gb', limit_in_frames: 120)
      end

      it { expect(family).to have_attributes(size: 8, failures: {}) }
    end

    context(
      'when it runs the ROM oam_dma/sources-GS of Mooneye',
      test_rom: 'mooneye-test-suite/acceptance/oam_dma/sources-GS.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite/acceptance/oam_dma/sources-GS.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM mbc1_rom_4banks of the older Mooneye',
      test_rom: 'mooneye-test-suite-wilbertpol/emulator-only/mbc1_rom_4banks.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('mooneye-test-suite-wilbertpol/emulator-only/mbc1_rom_4banks.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROMs of GBMicrotest about the PPU after the boot ROM',
      test_rom: 'gbmicrotest/poweron_ly_000.gb'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          'gbmicrotest/poweron_{bgp,dma,if,lcdc,obp0,obp1,scx,scy,wx,wy}_*.gb',
          'gbmicrotest/poweron_{ly,lyc,oam,stat,vram}_*.gb'
        )
      end

      it { expect(family).to have_attributes(size: 55, failures: {}) }
    end

    context(
      'when it runs the ROMs of GBMicrotest about turning the LCD on',
      test_rom: 'gbmicrotest/lcdon_to_ly1_a.gb'
    ) do
      subject(:family) { TestRoms::RomFamily.new('gbmicrotest/lcdon_{to,halt,nops}_*.gb') }

      it { expect(family).to have_attributes(size: 39, failures: {}) }
    end

    context(
      'when it runs the ROMs of GBMicrotest about the lines 65, 144 and 153',
      test_rom: 'gbmicrotest/line_153_ly_a.gb'
    ) do
      subject(:family) { TestRoms::RomFamily.new('gbmicrotest/line_*.gb') }

      it { expect(family).to have_attributes(size: 37, failures: {}) }
    end

    context 'when it runs the ROMs of GBMicrotest about LYC', test_rom: 'gbmicrotest/int_lyc_halt.gb' do
      subject(:family) { TestRoms::RomFamily.new('gbmicrotest/{lyc,int_lyc}*.gb') }

      it { expect(family).to have_attributes(size: 19, failures: {}) }
    end

    context(
      'when it runs the ROMs of GBMicrotest about the interrupt of mode 2',
      test_rom: 'gbmicrotest/int_oam_halt.gb'
    ) do
      subject(:family) { TestRoms::RomFamily.new('gbmicrotest/{oam_int,int_oam}_*.gb') }

      it { expect(family).to have_attributes(size: 14, failures: {}) }
    end

    context(
      'when it runs the ROMs of GBMicrotest about the locks of VRAM and OAM',
      test_rom: 'gbmicrotest/oam_read_l0_a.gb'
    ) do
      subject(:family) { TestRoms::RomFamily.new('gbmicrotest/{oam,vram}_{read,write}_*.gb') }

      it { expect(family).to have_attributes(size: 37, failures: {}) }
    end

    context 'when it runs the ROMs of GBMicrotest about VBlank', test_rom: 'gbmicrotest/int_vblank1_halt.gb' do
      subject(:family) { TestRoms::RomFamily.new('gbmicrotest/{vblank,int_vblank}*.gb') }

      it { expect(family).to have_attributes(size: 24, failures: {}) }
    end

    context(
      'when it runs the ROMs of GBMicrotest about the interrupt of mode 0',
      test_rom: 'gbmicrotest/int_hblank_halt_scx0.gb'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          'gbmicrotest/hblank_int_{di,if,l,scx0}*.gb',
          'gbmicrotest/int_hblank_{halt,incs,nops}_scx0*.gb'
        )
      end

      it { expect(family).to have_attributes(size: 15, failures: {}) }
    end

    context(
      'when it runs the ROMs of GBMicrotest about writes to STAT',
      test_rom: 'gbmicrotest/stat_write_glitch_l0_a.gb'
    ) do
      subject(:family) { TestRoms::RomFamily.new('gbmicrotest/stat_write_glitch_{l0_*,l1_*,l143_*,l154_[abc]}.gb') }

      it { expect(family).to have_attributes(size: 14, failures: {}) }
    end

    context 'when it runs the ROMs of GBMicrotest about HALT', test_rom: 'gbmicrotest/halt_bug.gb' do
      subject(:family) do
        TestRoms::RomFamily.new(
          'gbmicrotest/{halt_bug,halt_op_dupe,is_if_set_during_ime0}.gb',
          'gbmicrotest/int_hblank_halt_bug*.gb'
        )
      end

      it { expect(family).to have_attributes(size: 5, failures: {}) }
    end

    context(
      'when it runs the ROMs of the older Mooneye about the interrupts of the PPU',
      test_rom: 'mooneye-test-suite-wilbertpol/acceptance/gpu/intr_0_timing.gb'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          'mooneye-test-suite-wilbertpol/acceptance/gpu/intr_{[012]_timing,1_2_timing-GS,2_0_timing}.gb',
          'mooneye-test-suite-wilbertpol/acceptance/gpu/intr_2_{mode3_timing,oam_ok_timing}.gb',
          'mooneye-test-suite-wilbertpol/acceptance/gpu/intr_2_mode0_{timing,scx[1238]_timing_nops}.gb',
          'mooneye-test-suite-wilbertpol/acceptance/gpu/{lcdon_mode_timing,stat_irq_blocking,stat_write_if-GS}.gb',
          'mooneye-test-suite-wilbertpol/acceptance/gpu/{vblank_if_timing,vblank_stat_intr-GS}.gb',
          limit_in_frames: 120
        )
      end

      it { expect(family).to have_attributes(size: 17, failures: {}) }
    end

    context(
      'when it runs the ROMs of the older Mooneye about LY and LYC',
      test_rom: 'mooneye-test-suite-wilbertpol/acceptance/gpu/ly143_144_145.gb'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          'mooneye-test-suite-wilbertpol/acceptance/gpu/{ly00_01_mode0_2,ly00_mode0_2-GS,ly00_mode1_0-GS}.gb',
          'mooneye-test-suite-wilbertpol/acceptance/gpu/{ly00_mode2_3,ly00_mode3_0,ly143_*,ly_*-GS}.gb',
          limit_in_frames: 120
        )
      end

      it { expect(family).to have_attributes(size: 17, failures: {}) }
    end

    # How long the scroll, the window and the objects make a line, seen from many sides.
    context(
      'when it runs the ROMs of both Mooneye about the length of mode 3',
      :slow,
      test_rom: 'mooneye-test-suite/acceptance/ppu/intr_2_mode0_timing_sprites.gb'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          'mooneye-test-suite/acceptance/ppu/{hblank_ly_scx_timing-GS,intr_2_mode0_timing_sprites}.gb',
          'mooneye-test-suite-wilbertpol/acceptance/gpu/hblank_ly_scx_timing{-GS,_nops,_variant_nops}.gb',
          'mooneye-test-suite-wilbertpol/acceptance/gpu/intr_2_mode0_{scx[4567],sprites*}_timing_nops.gb',
          'mooneye-test-suite-wilbertpol/acceptance/gpu/intr_2_mode0_timing_sprites*.gb',
          limit_in_frames: 400
        )
      end

      it { expect(family).to have_attributes(size: 15, failures: {}) }
    end

    context(
      'when it runs the ROMs of GBMicrotest about the length of mode 3',
      :slow,
      test_rom: 'gbmicrotest/ppu_sprite0_scx0_a.gb'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          'gbmicrotest/hblank_{int_scx[1-7],scx}*.gb',
          'gbmicrotest/int_hblank_{halt,incs,nops}_scx[1-7]*.gb',
          'gbmicrotest/{ppu_sprite0,sprite,win}*.gb'
        )
      end

      it { expect(family).to have_attributes(size: 149, failures: {}) }
    end

    context(
      'when it runs the ROMs of Mooneye about the OAM DMA',
      test_rom: 'mooneye-test-suite/acceptance/oam_dma_start.gb'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new('oam_dma_*.gb', 'oam_dma/{basic,reg_read}.gb', 'bits/mem_oam.gb', directory:)
      end

      let(:directory) { File.join(TestRoms::DIRECTORY, 'mooneye-test-suite/acceptance') }

      it { expect(family).to have_attributes(size: 6, failures: {}) }
    end

    # They start a DMA to see in which machine cycle the CPU reads or writes.
    context(
      'when it runs the ROMs of Mooneye that measure the CPU with a DMA',
      test_rom: 'mooneye-test-suite/acceptance/call_timing.gb'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          '{add_sp_e,jp,jp_cc,ld_hl_sp_e,push,ret,ret_cc,reti,rst}_timing.gb',
          '{call,call_cc}_timing{,2}.gb',
          directory:
        )
      end

      let(:directory) { File.join(TestRoms::DIRECTORY, 'mooneye-test-suite/acceptance') }

      it { expect(family).to have_attributes(size: 13, failures: {}) }
    end

    context 'when it runs the ROM poweron_joy_000 of GBMicrotest', test_rom: 'gbmicrotest/poweron_joy_000.gb' do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('gbmicrotest/poweron_joy_000.gb')) }

      it { expect(run.result).to be_passed }
    end

    context 'when it runs the ROMs of GBMicrotest about the OAM DMA', test_rom: 'gbmicrotest/dma_timing_a.gb' do
      subject(:family) { TestRoms::RomFamily.new('gbmicrotest/{dma_0x*,dma_timing_a,poweron_dma_000}.gb') }

      it { expect(family).to have_attributes(size: 7, failures: {}) }
    end

    context 'when it runs the ROM halt_bug of Blargg', test_rom: 'blargg/halt_bug.gb' do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/halt_bug.gb')) }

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

    context(
      'when it runs the ROM dmg_sound 01-registers of Blargg',
      test_rom: 'blargg/dmg_sound/rom_singles/01-registers.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/dmg_sound/rom_singles/01-registers.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM dmg_sound 02-len ctr of Blargg',
      test_rom: 'blargg/dmg_sound/rom_singles/02-len ctr.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/dmg_sound/rom_singles/02-len ctr.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM dmg_sound 03-trigger of Blargg',
      test_rom: 'blargg/dmg_sound/rom_singles/03-trigger.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/dmg_sound/rom_singles/03-trigger.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM dmg_sound 04-sweep of Blargg',
      test_rom: 'blargg/dmg_sound/rom_singles/04-sweep.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/dmg_sound/rom_singles/04-sweep.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM dmg_sound 05-sweep details of Blargg',
      test_rom: 'blargg/dmg_sound/rom_singles/05-sweep details.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/dmg_sound/rom_singles/05-sweep details.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM dmg_sound 06-overflow on trigger of Blargg',
      test_rom: 'blargg/dmg_sound/rom_singles/06-overflow on trigger.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/dmg_sound/rom_singles/06-overflow on trigger.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM dmg_sound 07-len sweep period sync of Blargg',
      test_rom: 'blargg/dmg_sound/rom_singles/07-len sweep period sync.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/dmg_sound/rom_singles/07-len sweep period sync.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM dmg_sound 08-len ctr during power of Blargg',
      test_rom: 'blargg/dmg_sound/rom_singles/08-len ctr during power.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('blargg/dmg_sound/rom_singles/08-len ctr during power.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM dmg_sound 09-wave read while on of Blargg',
      test_rom: 'blargg/dmg_sound/rom_singles/09-wave read while on.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('blargg/dmg_sound/rom_singles/09-wave read while on.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM dmg_sound 10-wave trigger while on of Blargg',
      test_rom: 'blargg/dmg_sound/rom_singles/10-wave trigger while on.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('blargg/dmg_sound/rom_singles/10-wave trigger while on.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM dmg_sound 11-regs after power of Blargg',
      test_rom: 'blargg/dmg_sound/rom_singles/11-regs after power.gb'
    ) do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/dmg_sound/rom_singles/11-regs after power.gb')) }

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM dmg_sound 12-wave write while on of Blargg',
      test_rom: 'blargg/dmg_sound/rom_singles/12-wave write while on.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('blargg/dmg_sound/rom_singles/12-wave write while on.gb'))
      end

      it { expect(run.result).to be_passed }
    end

    # The twelve of them in one, which goes from one to the next by itself.
    context 'when it runs the ROM dmg_sound of Blargg', :slow, test_rom: 'blargg/dmg_sound/dmg_sound.gb' do
      subject(:run) { TestRoms::RomRun.from_file(test_rom_path('blargg/dmg_sound/dmg_sound.gb')) }

      it { expect(run.result).to be_passed }
    end

    context 'when it runs the ROMs of Mooneye for the Color', test_rom: 'mooneye-test-suite/misc/boot_hwio-C.gb' do
      subject(:family) do
        TestRoms::RomFamily.new(
          'mooneye-test-suite/misc/**/{*C,*-cgb,*-cgbABCDE}.gb',
          limit_in_frames: 400,
          model_name: 'cgb'
        )
      end

      it { expect(family).to have_attributes(size: 5, failures: {}) }
    end

    # Those for the revision C of the CPU, whose picture ours has, that change the speed or measure what depends on it.
    # The others of the suite are known gaps (docs/test-roms.md).
    context(
      'when it runs the ROMs of AGE that change the speed of the Color',
      :slow,
      test_rom: 'age-test-roms/speed-switch/spsw-div-cgbBCE.gb'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          'age-test-roms/speed-switch/spsw-{div,mode0,stop-prefetch}-cgbBCE.gb',
          'age-test-roms/speed-switch/spsw-tima-cgbBC.gb',
          'age-test-roms/stat-mode*/*-ds-cgbBCE.gb',
          'age-test-roms/{oam,vram}/*-{cgbBCE,dmgC-cgbBC}.gb',
          limit_in_frames: 600,
          model_name: 'cgb'
        )
      end

      it { expect(family).to have_attributes(size: 10, failures: {}) }
    end

    # It doubles the speed by itself on the Color.
    context(
      'when it runs the ROM mem_timing of Blargg on the Color',
      :slow,
      test_rom: 'blargg/mem_timing/mem_timing.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun.from_file(test_rom_path('blargg/mem_timing/mem_timing.gb'), model_name: 'cgb')
      end

      it { expect(run.result).to be_passed }
    end

    context(
      'when it runs the ROM cpu_instrs of Blargg on the Color',
      :slow,
      test_rom: 'blargg/cpu_instrs/cpu_instrs.gb'
    ) do
      subject(:run) do
        TestRoms::RomRun
          .from_file(test_rom_path('blargg/cpu_instrs/cpu_instrs.gb'), limit_in_frames: 3600, model_name: 'cgb')
      end

      it { expect(run.result).to be_passed }
    end
  end

  # What the screen shows, or whether there is a sound, after some frames, as the names of the files have it.
  describe '#run_frame' do
    context(
      'when it runs the ROMs of Gambatte about the first channel',
      :slow,
      test_rom: 'gambatte/sound/ch1_init_pos_1_dmg08_outaudio0_cgb04c_outaudio1.gbc'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new('gambatte/sound/ch1_*_dmg08_{cgb04c_out,out}*.gbc')
      end

      it { expect(family).to have_attributes(size: 69, wrong_answers: {}) }
    end

    context(
      'when it runs the ROMs of Gambatte about the second channel',
      :slow,
      test_rom: 'gambatte/sound/ch2_init_env_counter_timing_1_dmg08_cgb04c_outaudio0.gbc'
    ) do
      subject(:family) { TestRoms::RomFamily.new('gambatte/sound/ch2_*_dmg08_{cgb04c_out,out}*.gbc') }

      it { expect(family).to have_attributes(size: 44, wrong_answers: {}) }
    end

    context(
      'when it runs the ROMs of Gambatte about the third channel',
      :slow,
      test_rom: 'gambatte/sound/ch3_reset_nr4init_freq7fd_read_ff30_1_dmg08_cgb04c_out10.gbc'
    ) do
      subject(:family) { TestRoms::RomFamily.new('gambatte/sound/ch3_*_dmg08_{cgb04c_out,out}*.gbc') }

      it { expect(family).to have_attributes(size: 20, wrong_answers: {}) }
    end

    context(
      'when it runs the ROMs of Gambatte about the fourth channel',
      :slow,
      test_rom: 'gambatte/sound/ch4_late_div_write_nr52_1a_dmg08_cgb04c_outF8.gbc'
    ) do
      subject(:family) { TestRoms::RomFamily.new('gambatte/sound/ch4_*_dmg08_{cgb04c_out,out}*.gbc') }

      it { expect(family).to have_attributes(size: 6, wrong_answers: {}) }
    end

    context(
      'when it runs the ROMs of Gambatte that have their stack in the wave of the third channel',
      :slow,
      test_rom: 'gambatte/m1/lyc148_ly148_push_m1irq_late_enable_dmg08_cgb04c_out0.gbc'
    ) do
      subject(:family) { TestRoms::RomFamily.new('gambatte/m1/lyc14*_push_m1irq_late_enable_dmg08_*.gbc') }

      it { expect(family).to have_attributes(size: 3, wrong_answers: {}) }
    end
  end

  # The screen, compared with the picture that the suite expects.
  describe '#frame_buffer' do
    # A face, in which each feature is wrong if a rule of the objects is: https://github.com/mattcurrie/dmg-acid2
    context 'when it runs the ROM dmg-acid2', test_rom: 'dmg-acid2/dmg-acid2.gb' do
      subject(:comparison) { TestRoms::PictureComparison.of(test_rom_path('dmg-acid2/dmg-acid2.gb')) }

      it { expect(comparison.difference).to be_nil }
    end

    # The clock of the cartridge: https://github.com/aaaaaa123456789/rtc3test/blob/master/tests.md
    context 'when it runs the ROM rtc3test', test_rom: 'rtc3test/rtc3test.gb' do
      let(:rom_path) { test_rom_path('rtc3test/rtc3test.gb') }

      context 'and its basic tests are chosen', :slow do
        it 'has their picture on both consoles' do
          expect(TestRoms::ClockTest.picture_differences(rom_path, part: 'basic-tests')).to eq({})
        end
      end

      context 'and its range tests are chosen', :slow do
        it 'has their picture on both consoles' do
          expect(TestRoms::ClockTest.picture_differences(rom_path, part: 'range-tests')).to eq({})
        end
      end

      context 'and its sub-second writes are chosen', :slow do
        it 'has their picture on both consoles' do
          expect(TestRoms::ClockTest.picture_differences(rom_path, part: 'sub-second-writes')).to eq({})
        end
      end
    end

    context 'when it runs the ROM cgb-acid2', test_rom: 'cgb-acid2/cgb-acid2.gbc' do
      subject(:comparison) do
        TestRoms::PictureComparison
          .of(test_rom_path('cgb-acid2/cgb-acid2.gbc'), model_name: 'cgb')
      end

      it { expect(comparison.difference).to be_nil }
    end

    context 'when it runs the ROM cgb-acid-hell', test_rom: 'cgb-acid-hell/cgb-acid-hell.gbc' do
      subject(:comparison) do
        TestRoms::PictureComparison
          .of(test_rom_path('cgb-acid-hell/cgb-acid-hell.gbc'), model_name: 'cgb')
      end

      it { expect(comparison.difference).to be_nil }
    end

    # The colours of these are those that the boot ROM gives to a game that it does not know.
    context 'when it runs the ROM dmg-acid2 on the Color', test_rom: 'dmg-acid2/dmg-acid2.gb' do
      subject(:comparison) do
        TestRoms::PictureComparison
          .of(test_rom_path('dmg-acid2/dmg-acid2.gb'), model_name: 'cgb')
      end

      it { expect(comparison.difference).to be_nil }
    end

    context(
      'when it runs the ROM palettely of Scribbltests on the Color',
      test_rom: 'scribbltests/palettely/palettely.gb'
    ) do
      subject(:comparison) do
        TestRoms::PictureComparison
          .of(test_rom_path('scribbltests/palettely/palettely.gb'), model_name: 'cgb')
      end

      it { expect(comparison.difference).to be_nil }
    end

    context(
      'when it runs the ROM sprite_priority of Mooneye',
      test_rom: 'mooneye-test-suite/manual-only/sprite_priority.gb'
    ) do
      subject(:comparison) do
        TestRoms::PictureComparison
          .of(test_rom_path('mooneye-test-suite/manual-only/sprite_priority.gb'))
      end

      it { expect(comparison.difference).to be_nil }
    end

    context(
      'when it runs the ROM sprite_priority of Mooneye on the Color',
      test_rom: 'mooneye-test-suite/manual-only/sprite_priority.gb'
    ) do
      subject(:comparison) do
        TestRoms::PictureComparison
          .of(test_rom_path('mooneye-test-suite/manual-only/sprite_priority.gb'), model_name: 'cgb')
      end

      it { expect(comparison.difference).to be_nil }
    end

    context 'when it runs the ROM cpu_instrs of Blargg', :slow, test_rom: 'blargg/cpu_instrs/cpu_instrs.gb' do
      subject(:comparison) { TestRoms::PictureComparison.of(test_rom_path('blargg/cpu_instrs/cpu_instrs.gb')) }

      it { expect(comparison.difference).to be_nil }
    end

    context 'when it runs the MBC3 Bank Tester', test_rom: 'mbc3-tester/mbc3-tester.gb' do
      subject(:comparison) { TestRoms::PictureComparison.of(test_rom_path('mbc3-tester/mbc3-tester.gb')) }

      it { expect(comparison.difference).to be_nil }
    end

    context 'when it runs the ROM halt_bug of Blargg', test_rom: 'blargg/halt_bug.gb' do
      subject(:comparison) { TestRoms::PictureComparison.of(test_rom_path('blargg/halt_bug.gb')) }

      it { expect(comparison.difference).to be_nil }
    end

    context 'when it runs the ROM instr_timing of Blargg', test_rom: 'blargg/instr_timing/instr_timing.gb' do
      subject(:comparison) { TestRoms::PictureComparison.of(test_rom_path('blargg/instr_timing/instr_timing.gb')) }

      it { expect(comparison.difference).to be_nil }
    end

    context 'when it runs the ROM mem_timing of Blargg', test_rom: 'blargg/mem_timing/mem_timing.gb' do
      subject(:comparison) { TestRoms::PictureComparison.of(test_rom_path('blargg/mem_timing/mem_timing.gb')) }

      it { expect(comparison.difference).to be_nil }
    end

    context 'when it runs the ROM mem_timing-2 of Blargg', test_rom: 'blargg/mem_timing-2/mem_timing.gb' do
      subject(:comparison) { TestRoms::PictureComparison.of(test_rom_path('blargg/mem_timing-2/mem_timing.gb')) }

      it { expect(comparison.difference).to be_nil }
    end

    context(
      'when it runs the ROM firstwhite, which turns the LCD off and on',
      test_rom: 'little-things-gb/firstwhite.gb'
    ) do
      subject(:comparison) { TestRoms::PictureComparison.of(test_rom_path('little-things-gb/firstwhite.gb')) }

      it { expect(comparison.difference).to be_nil }
    end

    context 'when it runs the ROM lycscx of Scribbltests', test_rom: 'scribbltests/lycscx/lycscx.gb' do
      subject(:comparison) { TestRoms::PictureComparison.of(test_rom_path('scribbltests/lycscx/lycscx.gb')) }

      it { expect(comparison.difference).to be_nil }
    end

    context 'when it runs the ROM lycscy of Scribbltests', test_rom: 'scribbltests/lycscy/lycscy.gb' do
      subject(:comparison) { TestRoms::PictureComparison.of(test_rom_path('scribbltests/lycscy/lycscy.gb')) }

      it { expect(comparison.difference).to be_nil }
    end

    context 'when it runs the ROM palettely of Scribbltests', test_rom: 'scribbltests/palettely/palettely.gb' do
      subject(:comparison) { TestRoms::PictureComparison.of(test_rom_path('scribbltests/palettely/palettely.gb')) }

      it { expect(comparison.difference).to be_nil }
    end

    context 'when it runs the ROM scxly of Scribbltests', test_rom: 'scribbltests/scxly/scxly.gb' do
      subject(:comparison) { TestRoms::PictureComparison.of(test_rom_path('scribbltests/scxly/scxly.gb')) }

      it { expect(comparison.difference).to be_nil }
    end

    context(
      'when it runs the ROM statcount-auto of Scribbltests',
      test_rom: 'scribbltests/statcount/statcount-auto.gb'
    ) do
      subject(:comparison) { TestRoms::PictureComparison.of(test_rom_path('scribbltests/statcount/statcount-auto.gb')) }

      it { expect(comparison.difference).to be_nil }
    end

    context 'when it runs the ROM m3_bgp_change of Mealybug', test_rom: 'mealybug-tearoom-tests/ppu/m3_bgp_change.gb' do
      subject(:comparison) do
        TestRoms::PictureComparison
          .of(test_rom_path('mealybug-tearoom-tests/ppu/m3_bgp_change.gb'))
      end

      it { expect(comparison.difference).to be_nil }
    end

    context(
      'when it runs the ROMs of Gambatte that change SCX in the middle of a line',
      :slow,
      test_rom: 'gambatte/scx_during_m3/scx_0060c0/scx_during_m3_1.gbc'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          'gambatte/scx_during_m3/scx_0*/scx_during_m3_?.gbc',
          'gambatte/scx_during_m3/scx?_scx?_during_m3_1.gbc'
        )
      end

      it { expect(family).to have_attributes(size: 39, picture_differences: {}) }
    end

    context(
      'when it runs the ROMs of Gambatte that change SCY in the middle of a line',
      test_rom: 'gambatte/scy/scy_during_m3_1.gbc'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          'gambatte/scy/scy_during_m3_?.gbc',
          'gambatte/scy/scx3/scy_during_m3_?.gbc'
        )
      end

      it { expect(family).to have_attributes(size: 12, picture_differences: {}) }
    end

    # The other 8 of these ROMs disagree with those of Mealybug (plan 11, decision 4).
    context(
      'when it runs the ROMs of Gambatte that change the palette in the middle of a line',
      test_rom: 'gambatte/dmgpalette_during_m3/dmgpalette_during_m3_1.gb'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          'gambatte/dmgpalette_during_m3/dmgpalette_during_m3_{1,2,scx1_1,scx2_1}.gb',
          'gambatte/dmgpalette_during_m3/lycint_dmgpalette_during_m3_[12].gb',
          'gambatte/dmgpalette_during_m3/scx3/dmgpalette_during_m3_[123].gb'
        )
      end

      it { expect(family).to have_attributes(size: 9, picture_differences: {}) }
    end

    context(
      'when it runs the ROMs of Mealybug that change a register in a line with objects',
      test_rom: 'mealybug-tearoom-tests/ppu/m3_scy_change.gb'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          'm3_{bgp_change_sprites,obp0_change,scx_high_5_bits,scx_low_3_bits,scy_change}.gb',
          'm3_lcdc_{bg_en,bg_map,obj_en,obj_size,tile_sel,tile_sel_win,win_map}_change.gb',
          'm3_lcdc_{obj_en_change_variant,obj_size_change_scx}.gb',
          'm3_wx_{4_change,4_change_sprites,5_change}.gb',
          directory: File.join(TestRoms::DIRECTORY, 'mealybug-tearoom-tests/ppu')
        )
      end

      it { expect(family).to have_attributes(size: 17, picture_differences: {}) }
    end

    context(
      'when it runs the ROMs of Gambatte that change a register in a line with objects',
      :slow,
      test_rom: 'gambatte/scy/scy_during_m3_spx08_1.gbc'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          'gambatte/{bgtiledata/bgtiledata,bgtilemap/bgtilemap}_spx??_?.gbc',
          'gambatte/scy/scy_during_m3_spx??_[123].gbc',
          'gambatte/scx_during_m3/scx_during_m3_spx?.gbc'
        )
      end

      it { expect(family).to have_attributes(size: 47, picture_differences: {}) }
    end

    context(
      'when it runs the ROM m2_win_en_toggle of Mealybug',
      test_rom: 'mealybug-tearoom-tests/ppu/m2_win_en_toggle.gb'
    ) do
      subject(:comparison) do
        TestRoms::PictureComparison
          .of(test_rom_path('mealybug-tearoom-tests/ppu/m2_win_en_toggle.gb'))
      end

      it { expect(comparison.difference).to be_nil }
    end

    context(
      'when it runs the ROM m3_lcdc_win_en_change_multiple of Mealybug',
      test_rom: 'mealybug-tearoom-tests/ppu/m3_lcdc_win_en_change_multiple.gb'
    ) do
      subject(:comparison) do
        TestRoms::PictureComparison
          .of(test_rom_path('mealybug-tearoom-tests/ppu/m3_lcdc_win_en_change_multiple.gb'))
      end

      it { expect(comparison.difference).to be_nil }
    end

    context(
      'when it runs the ROM m3_window_timing of Mealybug',
      test_rom: 'mealybug-tearoom-tests/ppu/m3_window_timing.gb'
    ) do
      subject(:comparison) do
        TestRoms::PictureComparison
          .of(test_rom_path('mealybug-tearoom-tests/ppu/m3_window_timing.gb'))
      end

      it { expect(comparison.difference).to be_nil }
    end

    context(
      'when it runs the ROM m3_window_timing_wx_0 of Mealybug',
      test_rom: 'mealybug-tearoom-tests/ppu/m3_window_timing_wx_0.gb'
    ) do
      subject(:comparison) do
        TestRoms::PictureComparison
          .of(test_rom_path('mealybug-tearoom-tests/ppu/m3_window_timing_wx_0.gb'))
      end

      it { expect(comparison.difference).to be_nil }
    end

    context(
      'when it runs the ROM m3_wx_6_change of Mealybug',
      test_rom: 'mealybug-tearoom-tests/ppu/m3_wx_6_change.gb'
    ) do
      subject(:comparison) do
        TestRoms::PictureComparison
          .of(test_rom_path('mealybug-tearoom-tests/ppu/m3_wx_6_change.gb'))
      end

      it { expect(comparison.difference).to be_nil }
    end

    context(
      'when it runs the ROMs of Gambatte that show the window',
      test_rom: 'gambatte/window/on_screen/wx17_wxA5.gbc'
    ) do
      subject(:family) { TestRoms::RomFamily.new('gambatte/window/on_screen/w*.gbc') }

      it { expect(family).to have_attributes(size: 18, picture_differences: {}) }
    end

    context(
      'when it runs the ROMs of turtle-tests, about the line in which the window starts',
      test_rom: 'turtle-tests/window_y_trigger/window_y_trigger.gb'
    ) do
      subject(:family) { TestRoms::RomFamily.new('turtle-tests/*/*.gb') }

      it { expect(family).to have_attributes(size: 2, picture_differences: {}) }
    end

    context(
      'when it runs the ROMs of Gambatte about how the Color starts',
      :slow,
      test_rom: 'gambatte/display_startstate/ly_dmg08_out00_cgb04c_out90.gbc'
    ) do
      subject(:family) { TestRoms::RomFamily.new('gambatte/display_startstate/*cgb04c_out*.gbc', model_name: 'cgb') }

      it { expect(family).to have_attributes(size: 10, wrong_answers: {}) }
    end

    # Without `tc00_irq_late_retrigger_2`, a known gap, and those at double speed, which have `ds` in their names.
    context(
      'when it runs the ROMs of Gambatte about the timer on the Color',
      :slow,
      test_rom: 'gambatte/tima/tc01_irq_1_dmg08_cgb04c_outE0.gbc'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          'gambatte/div/*cgb04c_out*.gbc',
          'gambatte/tima/{tc01,tc00_[^i]}*cgb04c_out*.gbc',
          'gambatte/tima/tc00_irq_{[1-9],ifw_[1-9],late_retrigger_[13]}_*cgb04c_out*.gbc',
          model_name: 'cgb'
        )
      end

      it { expect(family).to have_attributes(size: 118, wrong_answers: {}) }
    end

    # Without `start_wait_trigger_int8_read_if_2`, a known gap, and those at double speed.
    context(
      'when it runs the ROMs of Gambatte about the serial port on the Color',
      :slow,
      test_rom: 'gambatte/serial/start_wait_read_sc_2_dmg08_out7F_cgb04c_out7D.gbc'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          'gambatte/serial/{div,nopx,start83,start_late}*cgb04c_out*.gbc',
          'gambatte/serial/start_wait_{c,r,s}*[^s]_[1-9]_*cgb04c_out*.gbc',
          'gambatte/serial/start_wait_trigger_int8_read_if_[13]_*cgb04c_out*.gbc',
          model_name: 'cgb'
        )
      end

      it { expect(family).to have_attributes(size: 39, wrong_answers: {}) }
    end

    # Against the pictures of the CPU CGB C. Without `m3_lcdc_obj_size_change_scx`, `m3_lcdc_tile_sel_win_change` and
    # `m3_wx_4_change_sprites`, which are known gaps (docs/test-roms.md).
    context(
      'when it runs the ROMs of Mealybug on the Color',
      :slow,
      test_rom: 'mealybug-tearoom-tests/ppu/m3_scy_change.gb'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          'mealybug-tearoom-tests/ppu/m2_win_en_toggle.gb',
          'mealybug-tearoom-tests/ppu/m3_{bgp_change,bgp_change_sprites,obp0_change,scy_change,scy_change2}.gb',
          'mealybug-tearoom-tests/ppu/m3_{window_timing,scx_low,scx_high}*.gb',
          'mealybug-tearoom-tests/ppu/m3_lcdc_{bg_en,bg_map,tile_sel,win_map}_change{,2}.gb',
          'mealybug-tearoom-tests/ppu/m3_lcdc_{obj_en_change,obj_en_change_variant,obj_size_change}.gb',
          'mealybug-tearoom-tests/ppu/m3_lcdc_{tile_sel_win_change2,win_en_change_multiple}.gb',
          model_name: 'cgb'
        )
      end

      it { expect(family).to have_attributes(size: 24, picture_differences: {}) }
    end

    context(
      'when it runs the ROMs of Gambatte about the maps and the window on the Color',
      :slow,
      test_rom: 'gambatte/bgtilemap/bgtilemap_spx08_1.gbc'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          'gambatte/bgtilemap/*[^s]_?.gbc',
          'gambatte/window/on_screen/w*.gbc',
          model_name: 'cgb'
        )
      end

      it { expect(family).to have_attributes(size: 34, picture_differences: {}) }
    end

    context(
      'when it runs the ROMs of Gambatte that change the scroll in the middle of a line, on the Color',
      :slow,
      test_rom: 'gambatte/scy/scy_during_m3_1.gbc'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          'gambatte/scy/**/scy_during_m3_{?,spx??_?}.gbc',
          'gambatte/scx_during_m3/scx_0*/scx_during_m3_?.gbc',
          model_name: 'cgb'
        )
      end

      it { expect(family).to have_attributes(size: 64, picture_differences: {}) }
    end

    # Those with `ds` or `lcdoffset` in their names change the speed.
    context(
      'when it runs the ROMs of Gambatte about the locks of the memories on the Color',
      :slow,
      test_rom: 'gambatte/cgbpal_m3/cgbpal_m3start_1_cgb04c_out1.gbc'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          'gambatte/{cgbpal_m3,oam_access,vram_m3,vramw_m3end}/**/*{[^s12],scx?}_[0-9]_*cgb04c_out*.gbc',
          model_name: 'cgb'
        )
      end

      it { expect(family).to have_attributes(size: 74, wrong_answers: {}) }
    end

    # Those with `ds` in their names change the speed.
    context(
      'when it runs the ROMs of Gambatte about LY and STAT on the Color',
      :slow,
      test_rom: 'gambatte/ly0/lycint152_ly0stat_2_dmg08_cgb04c_outC0.gbc'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          'gambatte/{enable_display,ly0,lyc153int_m2irq,lycm2int,lywrite}/**/*[^s]_[0-9]_*cgb04c_out*.gbc',
          'gambatte/{lcdirq_precedence,m0int_m0stat,m2int_m2irq,m2int_m3stat}/**/*[^s]_[0-9]_*cgb04c_out*.gbc',
          model_name: 'cgb'
        )
      end

      it { expect(family).to have_attributes(size: 135, wrong_answers: {}) }
    end

    # They measure how long the CPU takes to answer an interrupt, at both speeds.
    context(
      'when it runs the ROM interrupt_time of Blargg on the Color',
      test_rom: 'blargg/interrupt_time/interrupt_time.gb'
    ) do
      subject(:comparison) do
        TestRoms::PictureComparison
          .of(test_rom_path('blargg/interrupt_time/interrupt_time.gb'), model_name: 'cgb')
      end

      it { expect(comparison.difference).to be_nil }
    end

    # Without those that play the first two channels, some of which are known gaps (docs/test-roms.md).
    context(
      'when it runs the ROMs of Gambatte that change the speed',
      :slow,
      test_rom: 'gambatte/speedchange/speedchange_div_1_cgb04c_out00.gbc'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          'gambatte/speedchange/speedchange*{_div,_tima,m3stat,key1}*cgb04c_out*.gbc',
          'gambatte/speedchange/key1*cgb04c_out*.gbc',
          model_name: 'cgb'
        )
      end

      it { expect(family).to have_attributes(size: 163, wrong_answers: {}) }
    end

    context(
      'when it runs the ROMs of Gambatte about LY and STAT at double speed',
      :slow,
      test_rom: 'gambatte/ly0/lycint152_ly0stat_ds_1_cgb04c_outC1.gbc'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          'gambatte/{enable_display,halt,ly0,lyc153int_m2irq,m0int_m0stat}/**/*_ds_[0-9]_*cgb04c_out*.gbc',
          'gambatte/{m2int_m2irq,m2int_m2stat,m2int_m3stat,vramw_m3end}/**/*_ds_[0-9]_*cgb04c_out*.gbc',
          model_name: 'cgb'
        )
      end

      it { expect(family).to have_attributes(size: 130, wrong_answers: {}) }
    end

    context(
      'when it runs the ROMs of Gambatte about the objects at double speed',
      :slow,
      test_rom: 'gambatte/sprites/10spritesprline_1xposa0_m3stat_ds_1_cgb04c_out3.gbc'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new('gambatte/sprites/**/*_ds_[0-9]_*cgb04c_out*.gbc', model_name: 'cgb')
      end

      it { expect(family).to have_attributes(size: 309, wrong_answers: {}) }
    end

    # Without those that read back what a push left past OAM or in IF, which is as in the revision C of the CPU.
    context(
      'when it runs the ROMs of Gambatte about the conflicts of the OAM DMA on the Color',
      :slow,
      test_rom: 'gambatte/oamdma/oamdma_src0000_busypop7FFF_dmg08_cgb04c_out657665AA.gbc'
    ) do
      subject(:family) do
        TestRoms::RomFamily
          .new('gambatte/oamdma/oamdma_src*_busy{[^p],p[^u],push[^F]}*cgb04c_out*.gbc', model_name: 'cgb')
      end

      it { expect(family).to have_attributes(size: 293, wrong_answers: {}) }
    end

    # A CPU that changed its speed before, and is out of step with the PPU by 1, 2 or 3 dots. Without those that count the
    # interrupts of mode 2, 3 of which are known gaps (docs/architecture.md, Known gaps).
    context(
      'when it runs the ROMs of Gambatte about a CPU out of step with the LCD',
      :slow,
      test_rom: 'gambatte/lcd_offset/offset1_lyc8fint_m1stat_1_cgb04c_outC4.gbc'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          'gambatte/lcd_offset/*{m0irq,m1irq,stat,ly_count}*cgb04c_out*.gbc',
          'gambatte/m1/lycint*cgb04c_out*.gbc',
          model_name: 'cgb'
        )
      end

      it { expect(family).to have_attributes(size: 78, wrong_answers: {}) }
    end

    # The others hear the first step of a note, which is not the same in the revision C of the CPU, of which they are (plan
    # 31, decision 4), or are known gaps.
    context(
      'when it runs the ROMs of Gambatte about the sound on the Color',
      :slow,
      test_rom: 'gambatte/sound/ch2_init_env_counter_timing_2_dmg08_outaudio1_cgb04c_outaudio0.gbc'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          'gambatte/sound/ch1_{div_write,late_div}*cgb04c_out*.gbc',
          'gambatte/sound/ch1_init_reset_sweep_counter_timing_{?,11,12,nr52_?}_*cgb04c_out*.gbc',
          'gambatte/sound/ch[2-4]_*cgb04c_out*.gbc',
          model_name: 'cgb'
        )
      end

      it { expect(family).to have_attributes(size: 105, wrong_answers: {}) }
    end

    context 'when it runs the ROMs cgb_sound of Blargg', :slow, test_rom: 'blargg/cgb_sound/cgb_sound.gb' do
      subject(:family) do
        TestRoms::RomFamily.new('blargg/cgb_sound/rom_singles/*.gb', model_name: 'cgb', limit_in_frames: 1200)
      end

      it { expect(family).to have_attributes(size: 12, failures: {}) }
    end

    # Those with no revision of the CPU in their names, and the one of revisions D and E.
    context(
      'when it runs the ROMs of SameSuite about the sound',
      :slow,
      test_rom: 'same-suite/apu/channel_1/channel_1_sweep.gb'
    ) do
      subject(:family) do
        TestRoms::RomFamily
          .new('same-suite/apu/**/{*[^BCA0],*[^b]0,*cgbDE}.gb', model_name: 'cgb', limit_in_frames: 600)
      end

      it { expect(family).to have_attributes(size: 63, failures: {}) }
    end

    context 'when it runs the ROMs of SameSuite about the DMA to video RAM', test_rom: 'same-suite/dma/hdma_mode0.gb' do
      subject(:family) { TestRoms::RomFamily.new('same-suite/dma/*.gb', model_name: 'cgb') }

      it { expect(family).to have_attributes(size: 4, failures: {}) }
    end

    # Without the one in which the OAM DMA runs while the speed changes, which is a known gap.
    context(
      'when it runs the ROMs of Gambatte about the DMA to video RAM',
      :slow,
      test_rom: 'gambatte/dma/hdma_start_1_cgb04c_out0.gbc'
    ) do
      subject(:family) do
        TestRoms::RomFamily.new(
          'gambatte/dma/{dma,ff,gdma,late_gdma,hdma_[^t]}*cgb04c_out*.gbc',
          'gambatte/dma/hdma_transition_{[^s],speedchange_[^o]}*cgb04c_out*.gbc',
          'gambatte/irq_precedence/*hdma*cgb04c_out*.gbc',
          'gambatte/oamdma/*hdma*cgb04c_out*.gbc',
          model_name: 'cgb'
        )
      end

      it { expect(family).to have_attributes(size: 249, wrong_answers: {}) }
    end
  end
end

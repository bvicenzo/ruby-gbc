# Test ROMs

The judges of this emulator: programs, CPU cases and logs written by other people, which say whether the emulation is
right. This page says where they come from, how to fetch them, how each suite tells its result, and which ones pass.
Terms are in the [glossary](GLOSSARY.md).

None of these files is committed. Some have no licence that allows us to publish a copy, so we only download them.

## Fetching them

```sh
bundle exec rake test_roms:fetch             # everything
bundle exec rake 'test_roms:fetch[roms]'     # one group: roms, cpu_cases or cpu_logs
```

The files go to `spec/fixtures/test_roms/`. A second run downloads nothing, and a missing or damaged file is fetched
again. A checksum that does not match stops the run, and nothing of that ZIP or log is written; what was fetched before
it stays.

| Package | Group | Pinned version | Local path | Download | On disk | Fallback |
|---|---|---|---|---:|---:|---|
| [game-boy-test-roms](https://github.com/c-sp/game-boy-test-roms) | `roms` | release v7.0 | the top | 4 MB | 177 MB | none |
| [SingleStepTests/sm83](https://github.com/SingleStepTests/sm83) | `cpu_cases` | commit `f9c3021` | `sm83/` | 32 MB | 167 MB | [fork](https://github.com/bvicenzo/sm83) |
| [Gameboy Doctor](https://github.com/robert/gameboy-doctor) | `cpu_logs` | commit `cc74277` | `gameboy-doctor/` | 133 MB | 133 MB | [fork](https://github.com/bvicenzo/gameboy-doctor) |

- **What is pinned** is in `spec/fixtures/test_roms.yml`, the manifest. For a ZIP that we unpack, it is the unpacked
  files and not the ZIP, because GitHub does not promise that the ZIP of a commit keeps the same bytes.
- **To check the files by hand:** `cd spec/fixtures/test_roms && sha256sum --check --quiet .checksums/sm83.sha256`.
- **To move to a new version:** change the version in the manifest and fetch. The run fails and says which digest it
  found. Look at what changed, and then write that digest down.
- **The ROM collection has no fallback.** A fork on GitHub does not copy the files of a release, and Blargg's ROMs have
  no licence that lets us publish a copy.
- **The logs stay zipped.** Unpacked they take 1.86 GB, so they are read as a stream (plan 06).

## Using them in a spec

```ruby
context 'when it runs the cases of NOP', test_rom: 'sm83/00.json' do
  it { expect(Sm83Cases.sample(test_rom_path('sm83/00.json'))).to agree_with_the_cpu }
end
```

- The tag takes one path or a list of them, on a group or on an example. `local_rom: 'pokemon-red.gb'` and
  `local_rom_path` do the same for the user's own dumps in `roms/`.
- When a file is missing or damaged, the example is pending and shows the command to run.
- `Sm83Cases.sample` runs the first 20 cases of an opcode, for the fast suite, and `Sm83Cases.load` all 1000, in an
  example tagged `slow: true`.
- A path that no package has is an error, once every package is fetched. Before that it cannot be told from a missing
  file.

## The suites

"Registers" means that the ROM runs the instruction `LD B, B` when it ends, and that it passed if B, C, D, E, H and L
hold 3, 5, 8, 13, 21 and 34. "Picture" means that the screen is compared with a PNG file.

Where the columns come from, all read on 2026-12-23:

- **How it tells its result:** the `game-boy-test-roms-howto.md` in the folder of the suite. The exceptions are Blargg's
  text, whose source is in [plan 06](../plans/06-interrupts-halt-and-serial.md), and `sm83` and `gameboy-doctor`, which
  come from the README of their repositories.
- **Checks:** our summary of the suite's own README and of the names of its ROMs.
- **Licence:** the one the repository declares, or, for `little-things-gb`, the readme of each program.

| Suite | Checks | Licence | How it tells its result |
|---|---|---|---|
| [`blargg`](https://github.com/retrio/gb-test-roms) | CPU, timing, sound, OAM bug | none declared | text through the serial port or at `$A000` (plan 06), or picture |
| [`mooneye-test-suite`](https://github.com/Gekkio/mooneye-test-suite) | CPU, timers, interrupts, DMA, PPU timing, mappers | MIT | registers; picture for `manual-only/sprite_priority` |
| [`mooneye-test-suite-wilbertpol`](https://github.com/wilbertpol/mooneye-gb) | an older Mooneye with more PPU tests | GPL-3.0 | the same values, but it ends with the undefined opcode `$ED`; picture for `manual-only/sprite_priority` |
| [`same-suite`](https://github.com/LIJI32/SameSuite) | sound, DMA, interrupts, PPU | X11 | registers |
| [`dmg-acid2`](https://github.com/mattcurrie/dmg-acid2) | the picture of the DMG | MIT | picture, after `LD B, B` |
| [`cgb-acid2`](https://github.com/mattcurrie/cgb-acid2) | the picture of the Color | MIT | picture, after `LD B, B` |
| [`cgb-acid-hell`](https://github.com/mattcurrie/cgb-acid-hell) | a much harder picture of the Color | MIT | picture, after `LD B, B` |
| [`mealybug-tearoom-tests`](https://github.com/mattcurrie/mealybug-tearoom-tests) | changes to the picture in the middle of a line | MIT | picture, after `LD B, B` |
| [`age-test-roms`](https://github.com/c-sp/age-test-roms) | PPU timing, `HALT`, double speed | MIT | registers, or picture |
| [`gambatte`](https://github.com/pokemon-speedrunning/gambatte-core) | about 3500 small tests of everything | GPL-2.0 | after 15 frames, a value on the screen or sound, as the file name says; or picture, if there is a PNG next to the ROM |
| [`gbmicrotest`](https://github.com/aappleby/GBMicrotest) | timing, one detail per ROM | MIT | `$FF82` holds `$01` if it passed and `$FF` if it failed |
| [`mbc3-tester`](https://github.com/EricKirschenmann/MBC3-Tester-gb) | the ROM banks of the MBC3 | none declared | picture, after 41 frames, when the last bank has its tick |
| [`rtc3test`](https://github.com/aaaaaa123456789/rtc3test) | the clock of the MBC3 | Unlicense | picture, for each of three tests chosen with the buttons |
| [`scribbltests`](https://github.com/Hacktix/scribbltests) | the scroll, LYC and the window | MIT | picture, after 10 frames; 270 for `statcount-auto`. `fairylake`, `statcount` and `winpos` have no picture |
| [`strikethrough`](https://github.com/Hacktix/strikethrough.gb) | a strange behaviour of OAM DMA | MIT | picture, after half a second |
| [`turtle-tests`](https://github.com/Powerlated/TurtleTests) | on which line the window starts | none declared | picture, after half a second |
| [`bully`](https://github.com/Hacktix/BullyGB) | assorted details | MIT | picture, after half a second |
| [`little-things-gb`](https://github.com/pinobatch/little-things-gb) | the first frame, and LY at a button press | Zlib | picture |
| [`sm83`](https://github.com/SingleStepTests/sm83) | each opcode, 1000 cases | MIT | state after the instruction, and each bus access, compared with the case |
| [`gameboy-doctor`](https://github.com/robert/gameboy-doctor) | the CPU over Blargg's `cpu_instrs` | MIT | our log compared with the reference, line by line |

A picture made on the Color converts each 5-bit channel with `(x << 3) | (x >> 2)`
([frame buffer contract](architecture.md#frame-buffer-contract)). Gambatte's pictures are the exception. Each of their
channels mixes the three colours: red is `(R * 13 + G * 2 + B) / 2`, green is `(G * 3 + B) * 2` and blue is
`(R * 3 + G * 2 + B * 11) / 2`.

## Results

`TestRoms::RomRun` runs a ROM until it says whether it passed, for up to a minute of the console's time.
`spec/ruby/gbc/console_test_roms_spec.rb` has the ROMs that pass, and the table below has them too.

`TestRoms::PictureComparison` runs a ROM until its picture is ready, and compares it with the PNG file of its suite, as
shades and not as colours. `rake test_roms:compare ROM='<path>'` does it by hand, and leaves both pictures in
`tmp/pictures/`. When a picture is ready comes from the `game-boy-test-roms-howto.md` in the folder of each suite.

The `sm83` cases pass for 499 of the 500 opcodes that have them. They compare the registers, the memory, each machine
cycle, and whether interrupts are enabled or about to be. They also give the interrupt enable register, but only before
the instruction, so there is nothing to compare.

- **`10.json`, `STOP`, is not run.** Its cases say that the instruction has 1 byte, and the documentation says 2
  ([plan 05](../plans/05-cpu-control-flow.md), decision 1). Our own examples check it.
- **`76.json`, `HALT`, has 3 machine cycles.** The instruction takes 1, and the CPU is already at rest in the other 2.

The cases were translated from the CPU of another emulator, Ares, and not recorded on a console
([their README](https://github.com/SingleStepTests/sm83)), so the ROMs still have the last word.

The CPU agrees with the 11 logs of Gameboy Doctor from the first line to the last, 25 million instructions. The slow
suite compares the first 100 000 lines of each, and all of log 02, which has the interrupts and the timer at its end;
`rake 'cpu:doctor[number]'` compares a whole log. The emulator that made the logs is not the hardware in three points,
and the comparison follows it there, not our console:

- LY is always `$90`, as Gameboy Doctor asks;
- the 3 bits of IF with no source read 0. Mooneye's `if_ie_registers`, verified on consoles, says 1;
- the first instruction of an interrupt's handler has no line.

### How many pass

`RUBYOPT=--yjit bundle exec rake test_roms:report` runs the ROMs about the timing, the interrupts and the picture, and
writes this table. A group is for the DMG unless it says "on the Color"; the ROMs of Gambatte have an answer for each in
their names. The next table says why the others fail. "Not run" are those whose cartridge has a chip that the emulator
does not know yet. Gambatte has more folders, which wait for their plans: `speedchange` and others. The ROMs that change
the speed of the Color wait for plan 28, and are not counted.

<!-- report -->
| ROMs | Pass | Fail | Not run | Those that fail |
|---|---:|---:|---:|---|
| Mooneye, `acceptance/ppu` | 12 | 0 | 0 |  |
| Mooneye, timer and interrupts | 14 | 0 | 0 |  |
| Mooneye, OAM DMA | 6 | 0 | 0 |  |
| The older Mooneye, `acceptance/gpu` | 47 | 0 | 0 |  |
| GBMicrotest, timer | 58 | 0 | 0 |  |
| GBMicrotest, mode 0, objects and window | 166 | 0 | 0 |  |
| Mealybug, pictures of the DMG | 23 | 1 | 0 | `m3_lcdc_win_en_change_multiple_wx` |
| `dmg-acid2` and `strikethrough` | 1 | 1 | 0 | `strikethrough` |
| Gambatte, pictures of the DMG | 125 | 8 | 0 | `dmgpalette_during_m3_3`, `dmgpalette_during_m3_4`, `dmgpalette_during_m3_5`, `dmgpalette_during_m3_scx1_4`, `lycint_dmgpalette_during_m3_3`, `lycint_dmgpalette_during_m3_4`, `dmgpalette_during_m3_4`, `dmgpalette_during_m3_5` |
| Gambatte, `tima`, `div` and `serial` | 151 | 0 | 0 |  |
| Gambatte, `window` | 183 | 2 | 0 | `late_wy_FFto2_ly2_scx3_3_dmg08_cgb04c_out0`, `m2int_wxA6_spxA7_m0irq_2_dmg08_cgb04c_out2` |
| Gambatte, `sprites` | 95 | 1 | 0 | `10spritesPrLine_10xposA7_m0irq_2_dmg08_cgb04c_out2` |
| Gambatte, `oamdma` and `oam_access` | 410 | 7 | 0 | `late_sp00x_2_dmg08_cgb04c_out3`, `late_sp02x_2_dmg08_cgb04c_out3`, `oamdma_late_halt_stat_2_dmg08_cgb04c_out3`, `oamdma_srcFE00_busyread0000_dmg08_cgb04c_out0`, `oamdma_srcFE00_busyreadA000_dmg08_cgb04c_out0`, `oamdma_srcFE00_busyreadC000_dmg08_out0_cgb_xoutblank`, `oamdma_srcFE00_readFE00_dmg08_cgb04c_out0` |
| Gambatte, `halt` and `irq_precedence` | 82 | 13 | 0 | `late_m0int_halt_m0stat_scx2_3a_dmg08_cgb04c_out0`, `late_m0int_halt_m0stat_scx3_2b_dmg08_cgb04c_out2`, `late_m0int_halt_m0stat_scx3_3a_dmg08_cgb04c_out0`, `late_m0int_halt_m0stat_scx3_3b_dmg08_out0_cgb04c_out2`, `late_m0irq_halt_dec_scx2_2_dmg08_cgb04c_out6`, `late_m0irq_halt_dec_scx3_2_dmg08_cgb04c_out6`, `late_m0irq_halt_m0stat_scx3_2b_dmg08_cgb04c_out2`, `late_m0irq_halt_m0stat_scx3_3b_dmg08_cgb04c_out2`, `late_m0irq_retrigger_scx1_1_dmg08_cgb04c_outE2`, `late_m0irq_vs_tima_scx2_1_dmg08_cgb04c_out4` and 3 more |
| Gambatte, STAT, LY and mode 3 | 634 | 5 | 0 | `enable_wxA6_2x_spxA7_3_dmg08_cgb04c_out2`, `lycdisable_ff45_scx3_3_dmg08_cgb04c_out0`, `m2int_m0irq_scx3_ifw_2_dmg08_cgb04c_out0`, `m2int_m0irq_scx3_ifw_4_dmg08_cgb04c_out0`, `m0statwirq_scx2_2_dmg08_out2` |
| Gambatte, `sound` | 138 | 1 | 0 | `ch1_init_reset_sweep_counter_timing_nr52_1_dmg08_cgb04c_out1` |
| Blargg, `dmg_sound` | 12 | 0 | 0 |  |
| Mooneye, `misc`, on the Color | 3 | 2 | 0 | `boot_hwio-C`, `vblank_stat_intr-C` |
| The older Mooneye, `acceptance/gpu`, on the Color | 0 | 11 | 0 | `hblank_ly_scx_timing-C`, `ly00_mode1_2-C`, `ly_lyc-C`, `ly_lyc_0-C`, `ly_lyc_0_write-C`, `ly_lyc_144-C`, `ly_lyc_153-C`, `ly_lyc_153_write-C`, `ly_lyc_write-C`, `ly_new_frame-C` and 1 more |
| Gambatte, `display_startstate`, on the Color | 10 | 0 | 0 |  |
| Gambatte, `tima`, `div` and `serial`, on the Color | 157 | 2 | 0 | `tc00_irq_late_retrigger_2_dmg08_outE4_cgb04c_outE0`, `start_wait_trigger_int8_read_if_2_dmg08_outE8_cgb04c_outE0` |
| Gambatte, `window`, on the Color | 140 | 44 | 0 | `late_enable_afterVblank_4_dmg08_out3_cgb04c_out0`, `late_scx_late_wy_FFto4_ly4_wx00_2_dmg08_out3_cgb04c_out0`, `late_scx_late_wy_FFto4_ly4_wx20_2_dmg08_out3_cgb04c_out0`, `late_wy_10to0_ly1_2_dmg08_out3_cgb04c_out0`, `late_wy_10to1_ly1_2_dmg08_out3_cgb04c_out0`, `late_wy_1toFF_2_dmg08_out0_cgb04c_out3`, `late_wy_2toFF_2_dmg08_out0_cgb04c_out3`, `late_wy_FFto0_ly0_2_dmg08_out3_cgb04c_out0`, `late_wy_FFto0_ly2_2_dmg08_out3_cgb04c_out0`, `late_wy_FFto1_ly2_2_dmg08_out3_cgb04c_out0` and 34 more |
| Gambatte, `sprites`, on the Color | 67 | 4 | 0 | `10spritesPrLine_10xposA7_m0irq_2_dmg08_cgb04c_out2`, `late_sizechange_2_dmg08_out0_cgb04c_out3`, `late_sizechange_sp01_2_dmg08_out0_cgb04c_out3`, `late_sizechange_sp39_2_dmg08_out0_cgb04c_out3` |
| Gambatte, `oamdma` and `oam_access`, on the Color | 218 | 207 | 0 | `late_sp00x_2_dmg08_cgb04c_out3`, `late_sp02x_2_dmg08_cgb04c_out3`, `late_sp39x_4_cgb04c_out3`, `oamdma_late_halt_stat_2_dmg08_cgb04c_out3`, `oamdma_src0000_busypopDFFF_dmg08_out65766576_cgb04c_out657655AA`, `oamdma_src0000_busypopEFFF_dmg08_out65766576_cgb04c_out657655AA`, `oamdma_src0000_busypopFDFF_dmg08_out657665FF_cgb04c_out657655FF`, `oamdma_src0000_busypushE001_dmg08_out55AA1234_cgb04c_out6576AA55`, `oamdma_src0000_busypushF001_dmg08_out55AA1234_cgb04c_out6576AA55`, `oamdma_src0000_busypushFE01_dmg08_out65AA1298_cgb04c_out6576AA98` and 197 more |
| Gambatte, `halt` and `irq_precedence`, on the Color | 74 | 41 | 0 | `late_m0int_halt_m0stat_scx2_3a_dmg08_cgb04c_out0`, `late_m0int_halt_m0stat_scx3_1b_dmg08_out0_cgb04c_out2`, `late_m0int_halt_m0stat_scx3_2b_dmg08_cgb04c_out2`, `late_m0int_halt_m0stat_scx3_3a_dmg08_cgb04c_out0`, `late_m0int_halt_m0stat_scx3_4b_dmg08_out0_cgb04c_out2`, `late_m0irq_halt_dec_scx2_2_dmg08_cgb04c_out6`, `late_m0irq_halt_dec_scx3_2_dmg08_cgb04c_out6`, `late_m0irq_halt_m0stat_scx3_1b_dmg08_out0_cgb04c_out2`, `late_m0irq_halt_m0stat_scx3_2b_dmg08_cgb04c_out2`, `late_m0irq_halt_m0stat_scx3_3b_dmg08_cgb04c_out2` and 31 more |
| Gambatte, STAT, LY and mode 3, on the Color | 554 | 79 | 0 | `ly0_late_cgbpr_1_cgb04c_out55`, `ly0_late_cgbpw_1_cgb04c_outAA`, `ly0_late_cgbpw_2_cgb04c_out55`, `ly0_late_scx7_m3stat_scx0_2_dmg08_out87_cgb04c_out84`, `ly0_late_vramr_2_dmg08_outFF_cgb04c_out55`, `ly0_late_vramw_2_dmg08_out55_cgb04c_outAA`, `ly1_late_cgbpw_1_cgb04c_outAA`, `ly1_late_cgbpw_2_cgb04c_out55`, `early_ff41_response_1_cgb04c_out0`, `ff41_disable_2_dmg08_out0_cgb04c_out2` and 69 more |
| Gambatte, `sound`, on the Color | 122 | 17 | 0 | `ch1_init_pos_1_dmg08_outaudio0_cgb04c_outaudio1`, `ch1_init_pos_4_dmg08_outaudio1_cgb04c_outaudio0`, `ch1_init_pos_5_dmg08_outaudio1_cgb04c_outaudio0`, `ch1_init_pos_8_dmg08_outaudio0_cgb04c_outaudio1`, `ch1_init_reset_sweep_counter_timing_10_dmg08_outaudio0_cgb04c_outaudio1`, `ch1_init_reset_sweep_counter_timing_nr52_3_dmg08_out0_cgb04c_out1`, `ch2_init_env_counter_timing_1_dmg08_cgb04c_outaudio0`, `ch2_init_env_counter_timing_2_dmg08_outaudio1_cgb04c_outaudio0`, `ch2_init_env_counter_timing_3_dmg08_outaudio1_cgb04c_outaudio0`, `ch3_reset_nr4init_freq7fd_read_ff30_2_dmg08_outFF_cgb04c_out10` and 7 more |
<!-- /report -->

### One by one

| ROM | Model | Result | Plan | Notes |
|---|---|---|---|---|
| `mooneye-test-suite/misc`: `boot_regs-cgb`, `boot_div-cgbABCDE`, `bits/unused_hwio-C` | Color | passes | 25 | with no flag of the Color in their headers, they run in Non-CGB mode |
| `mooneye-test-suite/misc/boot_hwio-C.gb` | Color | fails | 26 | only for `$FF68` and `$FF6A`, the indexes of the palettes |
| `mooneye-test-suite/misc/ppu/vblank_stat_intr-C.gb` | Color | fails | 26 | the STAT interrupt of the line 144 comes a machine cycle before VBlank |
| `mooneye-test-suite/misc`: `boot_div-cgb0`, `boot_div-A`, `boot_regs-A` | Color | not run | | for the first Color and for the Game Boy Advance |
| `gambatte/display_startstate`: the 10 for the Color | Color | passes | 25 | |
| `gambatte`: 157 of the 159 of `tima`, `div` and `serial` for the Color | Color | passes | 25 | `tc00_irq_late_retrigger_2` and `start_wait_trigger_int8_read_if_2` wait for plan 28 |
| `gambatte/oamdma`: 195 of the 400 for the Color | Color | passes | 25 | the others wait for plan 28 |
| `gambatte`: 122 of the 139 of `sound` for the Color | Color | passes | 25 | the others wait for plan 31 |
| `gambatte`: `window`, `sprites`, `halt`, `irq_precedence`, STAT, LY and mode 3 | Color | passes, but for some | 26 | the table above has them |
| `blargg/dmg_sound/dmg_sound.gb`, and the 12 of `rom_singles` | DMG | passes | 22 | 04 to 07 since plan 21 |
| `mooneye-test-suite/acceptance/boot_hwio-dmgABCmgb` | DMG | passes | 22 | |
| `gambatte/sound`: 138 of the 139 marked `dmg08` | DMG | passes | 22 | 112 since plan 21. The other is a known gap: a sweep that ends a note some machine cycles late |
| `blargg/cpu_instrs/individual`, 01 to 11 | DMG | passes | 06 | 02 since plan 07 |
| `mooneye-test-suite/acceptance`: `boot_regs-dmgABC`, `ei_sequence`, `ei_timing`, `if_ie_registers`, `rapid_di_ei`, `reti_intr_timing`, `bits/reg_f`, `bits/unused_hwio-GS`, `instr/daa`, `interrupts/ie_push` | DMG | passes | 06 | |
| `mooneye-test-suite/acceptance`: the 13 of `timer`, `div_timing`, `boot_div-dmgABCmgb`, `serial/boot_sclk_align-dmgABCmgb`, `intr_timing`, `pop_timing`, `halt_ime1_timing` | DMG | passes | 07 | |
| `blargg/instr_timing`, `blargg/mem_timing/individual` | DMG | passes | 07 | |
| `gambatte`: the 151 of `tima`, `div` and `serial` marked `dmg08` | DMG | passes | 07 | tried by hand, by reading the tiles that they draw; the suite can have them when there is a picture |
| `gbmicrotest`: the 58 of `timer_*`, `div_*`, `poweron_div*` and `int_timer_*` | DMG | passes | 07 | tried by hand |
| `mooneye-test-suite/emulator-only/mbc1`: all 13 | DMG | passes | 08 | |
| `blargg/cpu_instrs/cpu_instrs.gb`, `blargg/mem_timing/mem_timing.gb` | DMG | passes | 08 | the full versions, which change banks |
| `gbmicrotest/mbc1_rom_banks.gb` | DMG | passes | 08 | tried by hand |
| `mooneye-test-suite-wilbertpol/emulator-only/mbc1_rom_4banks.gb` | DMG | passes | 10 | |
| `mooneye-test-suite/acceptance`: `di_timing-GS`, `halt_ime0_ei`, `halt_ime0_nointr_timing`, `halt_ime1_timing2-GS` | DMG | passes | 10 | each waits for a VBlank |
| `mooneye-test-suite/acceptance/ppu`: 10 of the 12 for the DMG | DMG | passes | 10 | |
| `mooneye-test-suite/acceptance/ppu`: `hblank_ly_scx_timing-GS`, `intr_2_mode0_timing_sprites` | DMG | passes | 14 | |
| `blargg/halt_bug.gb` | DMG | passes | 10 | |
| `mooneye-test-suite-wilbertpol/acceptance/gpu`: all 47 for the DMG | DMG | passes | 10, 14 | |
| `gbmicrotest`: 259 about LY, LYC, STAT, the locks, the interrupts of the PPU and `HALT` | DMG | passes | 10 | by families, with names that start alike |
| `gbmicrotest`: 149 of `hblank_int_scx*`, `hblank_scx*`, `int_hblank_*_scx*`, `sprite*`, `ppu_sprite0_*` and `win*` | DMG | passes | 14 | |
| `gbmicrotest`: `dma_0x*`, `dma_timing_a`, `poweron_dma_000` | DMG | passes | 13 | |
| `gbmicrotest`: `dma_basic`, `400-dma` | DMG | no answer | | their code never writes to `$FF82`; what is in `$FF80` is a program |
| `gbmicrotest/poweron_joy_000.gb` | DMG | passes | 15 | |
| `gbmicrotest`: 31 that never write an answer, such as `000-oam_lock`, `lcdon_write_timing`, `toggle_lcdc` and `ly_while_lcd_off` | DMG | no answer | | their code never writes to `$FF82` |
| `gbmicrotest/stat_write_glitch_l154_d.gb` | DMG | cannot pass | | it expects no request in IF, but VBlank's comes before and the ROM never clears it; `_c`, which does, passes |
| `gbmicrotest/halt_op_dupe_delay.gb` | DMG | cannot pass | | it expects `$55` in DIV, a time much longer than the ROM takes |
| `gambatte`: the folders about STAT, LY and mode 3 | DMG | passes, but for some | 14 | the table above has them. The three `m1/lyc14*_push_m1irq_late_enable` pass since plan 22: their stack is in the wave RAM of the sound |
| `blargg`: `cpu_instrs`, `halt_bug`, `instr_timing`, `mem_timing` and `mem_timing-2`, by their pictures | DMG | passes | 11 | |
| `little-things-gb/firstwhite.gb` | DMG | passes | 11 | the first picture after the LCD goes on is blank |
| `scribbltests`: `lycscx`, `lycscy`, `palettely`, `scxly`, `statcount-auto` | DMG | passes | 11 | |
| `mealybug-tearoom-tests/ppu/m3_bgp_change.gb` | DMG | passes | 11 | the only one of its folder with neither objects nor a window |
| `mealybug-tearoom-tests/ppu`: `m2_win_en_toggle`, `m3_lcdc_win_en_change_multiple`, `m3_window_timing`, `m3_window_timing_wx_0`, `m3_wx_6_change` | DMG | passes | 12 | the `DMG-blob` pictures |
| `mealybug-tearoom-tests/ppu`: the other 17 with a `DMG-blob` picture, but for the next | DMG | passes | 14 | |
| `mealybug-tearoom-tests/ppu/m3_lcdc_win_en_change_multiple_wx.gb` | DMG | fails | | a known gap: 3 pixels of the line 16 differ |
| `gambatte/window/on_screen`: the 18 with a picture for the DMG | DMG | passes | 12 | 14 of them have WX = 166 |
| `turtle-tests`: `window_y_trigger`, `window_y_trigger_wx_offscreen` | DMG | passes | 12 | |
| `dmg-acid2/dmg-acid2.gb` | DMG | passes | 13 | |
| `mooneye-test-suite/manual-only/sprite_priority.gb` | DMG | passes | 13 | |
| `mooneye-test-suite/acceptance`: `oam_dma_start`, `oam_dma_timing`, `oam_dma_restart`, `oam_dma/basic`, `oam_dma/reg_read`, `bits/mem_oam` | DMG | passes | 13 | |
| `mooneye-test-suite/acceptance/oam_dma/sources-GS.gb` | DMG | passes | 17 | |
| `mooneye-test-suite/emulator-only/mbc5`: all 8 | DMG | passes | 17 | |
| `mbc3-tester` | DMG | passes | 17 | its ROM has 4 MiB, which only an MBC30 reaches. Its notes say that the picture is ready after 40 frames, and ours is in the 41st. SameBoy goes through the same pictures (plan 17, decision 4) |
| `gambatte/oamdma`: 354 of the 393 for the DMG | DMG | passes | 13 | half of them have an MBC5, and run since plan 17 |
| `gambatte/oamdma`: 26 of `*_busypopFEFF` and `*_busypushFF01` | DMG | passes | 15 | they read or write JOYP |
| `gambatte/oamdma`: 14 of the 16 `late_sp*` | DMG | passes | 14 | they judge from which dot on, and until which, the PPU finds no object |
| `gambatte/oamdma`: `late_sp00x_2`, `late_sp02x_2` and `oamdma_late_halt_stat_2` | DMG | fails | | known gaps |
| `gambatte/oamdma`: 4 of `oamdma_srcFE00_*` | DMG | cannot pass | | they read work RAM that no program wrote, and ours starts with zeros |
| `gambatte/sprites`: 95 of 96 | DMG | passes | 14 | |
| `gambatte`: `halt/late_m0*`, `irq_precedence/late_m0irq_*`, `m2int_m0irq_scx3_ifw_*`, `m0statwirq_scx2_2` and `lycdisable_ff45_scx3_3` | DMG | fails | | a known gap: a write or a HALT in the very machine cycle in which mode 0 starts |
| `gambatte`: `enable_wxA6_2x_spxA7_3`, `m2int_wxA6_spxA7_m0irq_2`, `10spritesPrLine_10xposA7_m0irq_2` and `late_wy_FFto2_ly2_scx3_3` | DMG | fails | | known gaps of one dot: an object or a window at the very end of a line, and a WY written just before the window |
| `strikethrough/strikethrough.gb` | DMG | fails | | a known gap: an OAM DMA in the middle of mode 3; 7 pixels differ |
| `gambatte`: 47 of `bgtiledata`, `bgtilemap`, `scy` and `scx_during_m3`, with `spx` in the name | DMG | passes | 14 | |
| `gambatte`: 39 of `scx_during_m3` and 12 of `scy` | DMG | passes | 11 |  |
| `gambatte/dmgpalette_during_m3`: 9 of 17 | DMG | passes | 11 | |
| `gambatte/dmgpalette_during_m3`: the other 8 | DMG | not followed | 11 | they disagree with Mealybug's pictures about one dot ([plan 11](../plans/11-background.md), decision 4) |
| `bully/bully.gb` | DMG | fails | | on purpose: it asks for a RAM with random values at power on, and ours starts with zeros |
| `mooneye-test-suite/acceptance`: `add_sp_e_timing`, `call_timing`, `call_timing2`, `call_cc_timing`, `call_cc_timing2`, `jp_timing`, `jp_cc_timing`, `ld_hl_sp_e_timing`, `push_timing`, `ret_timing`, `ret_cc_timing`, `reti_timing`, `rst_timing` | DMG | passes | 13 | each starts an OAM DMA to see when the CPU reads |

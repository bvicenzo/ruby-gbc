# Architecture

How ruby-gbc is shaped and why. This document is the **single source of truth** for the architecture and the coding
conventions; `CLAUDE.md` only summarises it, and the plans record the history of each decision. When a plan changes a
decision, it updates this document and its [Decisions log](#decisions-log). New to emulators? Read
[`how-a-game-boy-works.md`](how-a-game-boy-works.md) first. Terms are in [`GLOSSARY.md`](GLOSSARY.md).

The emulator is being built plan by plan ([index](../plans/README.md)); so far it reads cartridges, and has the bus with
its clock, the CPU with its interrupts, the timer, the serial port, the joypad, the PPU and the sound, joined in a
`Console`. The PPU draws the whole picture, and the OAM DMA fills the table of the objects.
Everything marked **(hypothesis)** is a design to be confirmed or replaced by the plan named beside it; the rest is
settled.

## Purpose

ruby-gbc emulates the original Game Boy (`Dmg`) and the Game Boy Color (`Cgb`) in pure Ruby. It is a study project, with
three goals in order: learn the hardware, find out how fast an accurate emulator in Ruby can get, and keep the code
readable for people who do not know the hardware by heart. Readable code is the default. Less readable code enters only
with a measured gain, confined to a hot path, with its intent documented.

**Speed target:** real time under ZJIT, in a window with crackle-free audio, for DMG games and for CGB games in
double-speed mode. Real time is 4 194 304 dots a second over 70 224 dots a frame, **59.73 frames per second**
([Rendering](https://gbdev.io/pandocs/Rendering.html), [Specifications](https://gbdev.io/pandocs/Specifications.html)).
After that, the highest multiple of real time. YJIT and the interpreter are measured and reported, with no target. YJIT
was the target until Ruby 4.1 made ZJIT the faster, and [plan 40](../plans/40-zjit-as-the-default.md) took away the
holes that ZJIT left in the sound.

## Truth and reuse

1. **Hardware facts** come from the sources in `CLAUDE.md`, never from memory and never from ruby-nes. When sources
   disagree, the plan records the disagreement and a test ROM decides.
2. **Architecture and method** from ruby-nes are reused where they agree with the Game Boy's documentation. What does
   not agree is not adapted by force: it is dropped, and built from the documentation.
3. **Ruby performance** is not something the Game Boy's documentation can settle. An inherited finding holds until a
   measurement here contradicts it ([`inherited-findings.md`](inherited-findings.md)).

## Components

```text
+-----------------------------------------------------------------------------+
| Console: builds the parts for a model (Dmg or Cgb) and runs whole frames    |
+-----------------------------------------------------------------------------+
      |
   +-----+  every access: +1 machine cycle   +-----------------------------+
   | Cpu |---------------------------------->| Bus: address decoding, clock|
   +-----+                                   +-----------------------------+
      ^                                         |        |        |      |
      | pending interrupts                 cartridge   VRAM    WRAM    I/O registers
   +----------------------+                 (mapper)   OAM     HRAM      |
   | InterruptController  |<--- requests ---------------------------+    |
   |  IF, IE              |                                         |    |
   +----------------------+        Ppu   Timer   Serial   Joypad ---+----+
                                    |                        Apu --------+
                               frame buffer                   |
                                    |                      samples
                                    +------> Frontend <-------+
```

| Component | Responsibility | First plan |
|---|---|---|
| `Cartridge`, `Cartridge::Header` | the ROM file and what its header declares | 01 |
| `Mappers` | one class per mapper: ROM and RAM banks, cartridge RAM | 02 (none), 08, 17 |
| `Mappers::RealTimeClock` | the clock of some cartridges with an MBC3 | 30 |
| `Bus` | address decoding, work RAM and high RAM, the clock | 02 |
| `Cpu` | the SM83: registers, instructions, interrupt dispatch, HALT | 03-06 |
| `InterruptController` | the request and enable registers, IF and IE, and the nearest deadline of the devices | 06 |
| `Serial` | the link port with nothing connected | 06 |
| `SystemCounter` | the counter behind DIV, whose bits the timer, the serial port and the sound watch | 07 |
| `Timer` | TIMA, its overflow and its interrupt | 07 |
| `Ppu` | modes, STAT, the picture | 10-14 |
| `OamDma` | the copy of the 160 bytes of OAM, and its conflicts with the CPU | 13 |
| `Cgb::SpeedSwitch`, `Cgb::PausedPicture`, `Cgb::OamDma` | the two speeds of the CPU, what the PPU draws while it changes, and the conflicts of the OAM DMA on the Color | 28 |
| `Cgb::VideoDma`, `Cgb::BlockCopier` | when the Color copies to video RAM by itself, and the copy | 29 |
| `Cgb::Renderer` and the other parts of the Color's picture, `Cgb::PaletteMemory` | what the Color draws in another way, or at another moment, and the memory of its colours | 26 |
| `Dmg`, `Cgb`, `Cgb::NonCgbMode`, `Models` | what each console is made of and how it starts; which one plays a cartridge | 25 |
| `Start` | the two moments that a console may start from: after its boot ROM, or when it is turned on | 33 |
| `BootRom`, `BootRom::Overlay` | the program that shows the logo, read from a file, and its place in front of the cartridge | 33 |
| `Joypad`, `Joypad::Script` | the button matrix and its interrupt; the buttons of a whole run, written down before it | 15 |
| `Apu` | the sound: the clock of the notes, the channels, their mixture in samples, and the filter of the output | 21-22 |
| `Cgb::Sound`, `Cgb::SoundLevels` | what the channels of the Color do in another way, and the registers that tell their levels | 31 |
| `Debug` | looking at a run from outside: `Debug::Tracer` writes the CPU's state before each instruction, and `Debug::Stepper` tells what the next step will do | 05 |
| `Frontends::Driver` | runs the console frame by frame for a frontend: buttons in, picture and sound out; starts the JIT | 16 |
| `Frontends::Headless`, `Frontends::Window` | the frontends: with no window, and with one; never loaded by the core | 16, 18 |
| `Frontends::Controls` | what the one who plays wants, from all devices: the buttons held, and the actions of the window | 35 |
| `Frontends::Window::Keyboard`, `Frontends::Window::Gamepad` | the devices, by the names of their keys and buttons | 35 |
| `Frontends::Config` | which keys and buttons do what, and the settings, as the file of the user says, and that file as text again; a mistake has its line | 35, 41 |
| `Frontends::Volume` | how loud the game is, and whether the sound was taken away | 41 |
| `Frontends::Screens` | what a menu is drawn with, at twice the size of the console: letters, colours, a cursor; and the presses of the buttons | 36 |
| `Frontends::Browser` | the list of the games of a folder, and the preview of the one in focus | 36 |
| `Frontends::Pausable` | the window of a game, with the menu that opens over it | 37 |
| `Frontends::Pause` | that menu, and the choice of a slot by its picture | 37 |
| `Frontends::Settings` | the screens of the menu that change the settings and the controls | 41 |
| `Frontends::MonitorAwake` | keeps the monitor on while somebody plays, in the way that the desktop has, if it has one | 42 |
| `Frontends::Window::Display` | the window of the system: its size, the full screen, and where the picture goes in it | 42 |
| `Frontends::Window::Picture` | the frame on the graphics card, whose shader turns the colours into those of the monitor | 18 |
| `Frontends::FramePacing` | waits, so that the game has the pace of the console, by the clock | 18 |
| `Frontends::SoundPacing` | the same, by the sound card: hands it the samples, and waits until it has room | 23 |
| `Frontends::Window::SoundStream` | the way of the samples to the sound card | 23 |
| `Frontends::WavFile` | the sound of a run in a file | 23 |
| `Saves` | the RAM and the clock that the battery of a cartridge keeps, in a file: where it is, how it is written, and when | 20, 30 |
| `Saves::StateSlots` and the other parts of the states | the whole console in a file, and the way back to it | 34 |
| `DataFolder`, `ConfigFolder` | the folders of the desktop where the saves and the boot ROMs of the user are, and the config file | 33, 35 |
| `CommandLine::Game`, `CommandLine::GameInWindow` | a ROM with the options of the command line, and what is needed to play it in a window | 36 |
| `CommandLine::Browser` | goes from the list to a game and back, in one window | 36 |
| `ErrorSentence` | why something failed, in a few words for who plays | 36 |
| `CommandLine::ConfigFile` | reads that file, or the one that the command line names, and writes it | 35, 41 |
| `CommandLine::Preferences` | what is on now, between the command line, the file and the screens; tells the window of each change | 41 |
| `CommandLine` | what `ruby-gbc` does with its arguments; every failure ends in one sentence | 16 |

**The APU raises no interrupt.** The five sources are VBlank, STAT, timer, serial and joypad
([Interrupt Sources](https://gbdev.io/pandocs/Interrupt_Sources.html)). So the APU never needs a deadline: it catches up
at accesses to its registers, at writes to DIV (which can advance its sequencer,
[DIV-APU](https://gbdev.io/pandocs/Audio_details.html#div-apu)) and at the end of a frame.

### Models

`Dmg` and `Cgb` are the hardware models. A CGB running a DMG game is in *Non-CGB mode*, which
[Pan Docs](https://gbdev.io/pandocs/CGB_Registers.html) distinguishes from both, so `Cgb::NonCgbMode` is the third.

Each is a module, and all three answer the same names (decision 41): what the console is made of, such as
`WORK_RAM_BANKS` and the bits of its serial port; what its boot ROM leaves, such as `registers_after_boot`; and
`own_registers`, the I/O registers that only it has. `Console` takes one as its `model`, and its parts read those names
when they are built: numbers, tables and devices. The parts of the picture are too different for that, so the model
builds them itself: `picture`, `renderer`, `frame_timing` and `stat_interrupt` (decision 42). After that nothing knows
the model, so **no hot path asks which one it runs on** (decision 9).

`Models.choose` gives the model of a cartridge. One whose header has bit 7 of `$0143` set runs on `Cgb`; any other runs
on `Dmg` unless the user asks for `Cgb` ([CGB flag](https://gbdev.io/pandocs/The_Cartridge_Header.html#0143--cgb-flag);
decision 1).

`Cgb::Register` is a device for the registers that only keep what is written: which bits a program can change, and which
read 1. Those that choose a bank also tell the memory. A bank that changes costs nothing in the next reads: the bus
keeps a table with the start of each window of work RAM, and `Ppu::VideoMemory` the distance from an address to its
byte.

## Bus

Source: [Memory Map](https://gbdev.io/pandocs/Memory_Map.html).

| Range | Contents | Answered by |
|---|---|---|
| `$0000-$3FFF` | ROM bank 0 | mapper |
| `$4000-$7FFF` | switchable ROM bank | mapper |
| `$8000-$9FFF` | video RAM, 2 banks on CGB | PPU |
| `$A000-$BFFF` | cartridge RAM | mapper |
| `$C000-$CFFF` | work RAM, bank 0 | bus |
| `$D000-$DFFF` | work RAM, banks 1-7 on CGB | bus |
| `$E000-$FDFF` | echo of `$C000-$DDFF` | bus |
| `$FE00-$FE9F` | object attribute memory (OAM) | PPU |
| `$FEA0-$FEFF` | not usable, depends on the revision | PPU |
| `$FF00-$FF7F` | I/O registers | each device |
| `$FF80-$FFFE` | high RAM | bus |
| `$FFFF` | interrupt enable (IE) | interrupt controller |

- Reads of an unlisted I/O address return `$FF`, writes are ignored, and undocumented bits of a register read 1
  ([I/O registers](https://gbdev.io/pandocs/Memory_Map.html#io-registers)).
- The bus splits the addresses by their 3 high bits, into 8 blocks of 8 KiB. The last block mixes four ranges and has a
  method of its own.
- Every address of `$FF00-$FFFF` has an entry in a table of devices. `Bus::Unmapped` fills the entries with no device
  and answers `$FF`, so no access tests whether a device is there. `Bus#connect(addresses, device)` puts a device in the
  table after the bus is built, because most devices need the bus's clock. A device answers `read(address)` and
  `write(address, value)`.
- `Bus#peek(address)` gives the byte that a read would, with no time passing. It is for whoever looks at the console
  from outside, such as `Debug::Tracer`, and no instruction uses it.
- A mapper answers `read_rom`, `write_rom`, `read_ram` and `write_ram`, with the address the CPU used, and
  `battery_ram`: what its battery keeps, or nil. `Mappers.build` chooses the class by the cartridge's type.
- Where nothing answers in the cartridge, reads give `$FF` too: resistors pull its lines to 1
  ([gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf), 3.1 and 13.1).
- Banked memory is one `Array` per memory, read through a table of window offsets (decision 22). `Mappers::BankWindows`
  holds the memories and the offsets, and does the reads; a mapper includes it, and only says which bank is in each
  window when one of its registers is written.
- A bank number past the end of a memory starts again from its first bank, by the real size of the memory. A RAM smaller
  than its window repeats in it. In an MBC3 with a clock, a number past what the chip reaches chooses nothing.
- While the OAM DMA runs, each access asks it whether they are on the same wires; the byte of a conflict comes from it.
  The bus keeps one boolean for that, so at other times an access tests only it (plan 13).
- VRAM and OAM are blocked to the CPU in some PPU modes
  ([Accessing video memory](https://gbdev.io/pandocs/Accessing_VRAM_and_OAM.html)), so an access there is a sync point.

## CPU

Sources: [CPU Registers and Flags](https://gbdev.io/pandocs/CPU_Registers_and_Flags.html),
[CPU Instruction Set](https://gbdev.io/pandocs/CPU_Instruction_Set.html),
[gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf) chapters 5 to 7.

- `Cpu#step` runs one instruction: it reads the opcode at the program counter, and `Cpu::Dispatch` runs it. The table is
  one method, with a line per opcode, to be compared with the published one.
- The opcode `$CB` is a prefix: the byte after it is an opcode of a second table, `Cpu::PrefixedDispatch`, with the same
  shape (decision 26).
- A line of the table reads the operand and calls an operation, which sets the flags that it changes. When the result
  can go to any register, the line keeps it, as in `@register_b = increment(@register_b)`; when it always goes to the
  same one, the operation does, as in `add(@register_b)`, whose sum goes to A. The operations are in `Cpu::Loads`,
  `Cpu::Arithmetic`, `Cpu::Logic`, `Cpu::Rotations`, `Cpu::SingleBits` and `Cpu::ControlFlow`.
- An instruction takes its time from its accesses: each machine cycle is one `read`, `write` or `idle` of the bus, in
  the documented order. There is no table of cycles.
- The CPU keeps each 8-bit register in a variable of its own, and each flag in a boolean of `Cpu::Flags`. A pair such as
  HL is combined when an instruction needs it (decision 23).
- `Cpu::Registers` is a copy of all the registers, with F as a byte. A CPU starts from one, and `Cpu#registers` gives
  one. It creates an object, so instructions never use it.
- `EI` has effect one instruction later ([Interrupts](https://gbdev.io/pandocs/Interrupts.html)): it leaves a note, and
  the next `step` enables the interrupts before it runs its instruction, so a `DI` there still wins.
- `HALT` and `STOP` put the CPU to rest, and an undefined opcode locks it up (decision 25). In the three, `running?` is
  false and each `step` only lets one machine cycle pass. `halted?`, `stopped?` and `locked?` tell which one it is, and
  `wakes_up?` whether there is something to wake up for: an interrupt after `HALT`, a button after `STOP`.
- `STOP` does not always stop. With a button held already it only halts, and with an interrupt pending too it does
  nothing ([chart](https://gbdev.io/pandocs/Reducing_Power_Consumption.html#using-the-stop-instruction)). While the
  console is stopped, `SystemCounter#hold` keeps the counter behind DIV at 0, and the timer and the serial port with it.
- On the Color, `STOP` changes the speed if a program prepared it in the register SPD (decision 44). The CPU then rests
  for 32 768 machine cycles, as after a `HALT` that ends by itself. The CPU knows only its `speed_switch`, which on the
  original never does anything.
- Before an instruction, `step` looks at `InterruptController#pending`. If the CPU takes interrupts and there is one,
  the step calls its handler instead: 3 idle machine cycles, and the two pushes of the program counter. The interrupt is
  chosen between the two pushes, so the first one, which can write to IE, still counts (decision 28).
- A pending interrupt ends `HALT`, in no time of its own, even when the CPU does not take interrupts. If it is pending
  already when `HALT` runs, the CPU does not rest, and the next byte is read twice: a
  [defect](https://gbdev.io/pandocs/halt.html#halt-bug) that the tests check.
- The CPU may **hold an opcode**: one that it has read, and has not run (decision 45). It does after that defect, and
  when it makes way for a copy to video RAM. The next step runs it, after the machine cycle in which it goes on. If an
  interrupt comes first, the opcode is given up, and the handler comes back to the byte before the program counter.
- On the Color, `Console#step` calls `Cpu#make_way_for_copy` when the DMA to video RAM asks for it. The CPU reads the
  next opcode, and the clock goes on for the whole copy. While the CPU rests nothing is copied. It tells its
  `video_dma` when it goes to rest and when it wakes up, which on the original does nothing.

## Clock model

**Units.** Time is counted in **dots**: 4 194 304 a second, the same in both speeds. A machine cycle is 4 dots in normal
speed and 2 in double speed ([Rendering](https://gbdev.io/pandocs/Rendering.html)).

1. **The clock advances at every bus access** (decision 6). `Bus#read` and `Bus#write` add the dots of one machine cycle
   to an Integer; `Bus#idle` does the same for a machine cycle with no access. The amount is an instance variable, 4 or
   2, so double speed costs no test. During an access the clock says exactly when it happens. The clock advances
   before the access, so the access falls at the end of its machine cycle. On the bus of the cartridge and of work RAM,
   the hardware reads in the last quarter of the cycle and writes in its second half
   ([gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf), figures C.9 and C.10). We assume the same for the registers,
   which the figures do not show.
   *(Plan 09 tried the clock in the CPU instead, with no clear gain under YJIT; what the exact clock costs in all was
   not measured. Hypothesis: that the end is the right place, confirmed by the test ROMs of plans 06, 07 and 14.)*
2. **Components catch up on access.** Before a device answers an access that depends on time, it runs up to the clock.
3. **Deadlines.** Each component that can interrupt the CPU gives the dot of its next event: the PPU's next enabled
   interrupt or VBlank, the timer's overflow, the serial transfer's end; on CGB also the next HBlank of a running HDMA.
   The interrupt controller keeps the nearest of them, `next_deadline`, and a component calls `deadline_changed` when
   its own moves. After each instruction the console only compares that number with the clock, and calls the components
   when it comes (+14% on the CPU alone, plan 09).
4. **Interrupts are pushed.** Components call `InterruptController#request(source)`; the controller keeps the pending
   set, IF & IE, up to date. The CPU reads one Integer per instruction. A program can read IF in the middle of an
   instruction, when a component is still behind the clock, so the controller lets those that `attach` gave it catch up
   first. The CPU looks at the interrupts at the end of the machine cycle that fetches the next instruction, and gives
   that instruction up if there is one. So after each instruction `Console#step` lets the components go one machine
   cycle ahead of the clock. No program can see it, because the first access of an instruction comes after its fetch.
   Whoever looks from outside with `Bus#peek` can. A CPU at rest fetches nothing, and looks sooner: that of the DMG in
   the middle of its machine cycle, so there the components go only 2 dots ahead, and that of the Color at the end of
   it, so they go no further than the clock (decision 31). Each model says it in `DOTS_UNTIL_LOOK_AT_REST`. On the DMG,
   VBlank and LYC come in the first half of a machine cycle, so a halted CPU notices them as soon as one that runs
   would. The timer, mode 0 and mode 2 (but for line 0) come after the middle, and it notices them one machine cycle
   later.
5. **HALT and STOP jump.** A CPU at rest does nothing until an interrupt is pending
   ([halt](https://gbdev.io/pandocs/halt.html)) or, after `STOP`, until whoever plays holds a button, which only happens
   between frames. So in `Console#run_frame` the clock moves straight to the next deadline. The PPU always has one,
   because it ends a frame at VBlank, or, with the LCD off, when the time of a frame has passed. `Console#step` does not
   jump: it is for whoever watches each instruction.
6. **Reading a position does not draw** (decision 8), but near the end of a line. Games poll LY and STAT in tight loops.
   Those reads need the PPU's position, not its pixels, so they compute it from the clock and leave the drawing pending.
   Only three things force it: a write that changes the picture (VRAM, OAM, LCDC, the scroll, the window, the palettes,
   or the start of an OAM DMA), the end of the frame, and a question about whether a line is over, which none is before
   its dot 253. Nothing is drawn at the end of each line.
7. **The renderer says when a line ends** (decision 34). The scroll, the window, the objects and any write in the middle
   of the line make it longer ([Mode 3 length](https://gbdev.io/pandocs/Rendering.html#mode-3-length)), and the renderer
   already does all of that. So the interrupt of mode 0 has a deadline at the first dot in which the line can end, and
   another if it has not.

8. **A change of speed is told, not asked.** `Cgb::SpeedSwitch` tells it once to each part that it concerns, and each
   keeps its own numbers for the speed that it has:

   | Part | At double speed |
   |---|---|
   | `Bus` | 2 dots in a machine cycle |
   | `SystemCounter` | goes up twice in each dot, and the timer and the serial port, which count in its values, with it |
   | the sequencer of the sound | watches the bit above the usual one, and keeps its rate |
   | `Timer` | the reload comes a machine cycle after the overflow, so 2 dots |
   | `Cpu` | the request of the interrupt that it answers is discarded sooner |
   | `OamDma` | a byte in each machine cycle, so every 2 dots |
   | `Cgb::VideoDma` | nothing, but a block that waits for the CPU is copied in the pause |
   | `Cgb::FrameTiming`, `Cgb::Renderer`, `Cgb::StatInterrupt` | the CPU looks at the picture in other dots, and its writes count sooner |

   The picture and the sound go on in dots, and never know. The change itself takes 4 dots, or 1 on the way back
   ([plan 28](../plans/28-double-speed.md), decision 5), so afterwards the CPU may look at the PPU in dots that are not
   multiples of 4 from the start of a line. No game of the original sees that.

**Why ruby-nes' model is not reused as it is.** It charges an instruction's cycles at once and assumes the data access
is on the last one. SM83 instructions access memory on several machine cycles: `INC (HL)` reads on one and writes on the
next ([gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf), "INC (HL)"), and Blargg's `mem_timing` checks it. The idea of
catch-up agrees with the Game Boy; the shortcut does not, so it stays behind.

## Rendering

- A line is drawn in two ways. Dot by dot, `LineDrawer#draw_dot` models the
  [pixel FIFO](https://gbdev.io/pandocs/pixel_fifo.html), and defines what is right. Many dots at once,
  `LineDrawer::Leaps` gives the same in less time: a leap goes to the next event, which is a dot in which something may
  change (decisions 14 and 40). To understand the hardware, read only the first.
- Both ways must give the same pixels, and end the line in the same dot. Specs draw the same lines both ways, with
  writes in every dot and with random ones, and compare them.
- `Ppu::Renderer` goes from line to line, and alone knows from which dot each write counts
  ([plan 14](../plans/14-mode-3-timing.md#when-a-write-counts)). `Ppu::LineDrawer` draws a line, dot by dot, with the
  others:
  - `Ppu::PixelQueue` has the pixels that wait to come out, and `Ppu::BackgroundFetcher` reads their tiles, of the
    background or of the window. `Ppu::WindowPosition` says in which column the window starts and which of its rows
    comes next ([rules](../plans/12-window.md#when-the-window-starts)).
  - `Ppu::ObjectSearch` finds the objects of a line, `Ppu::ObjectReader` reads each when the pixels get to it, and
    `Ppu::ObjectLine` has their pixels, laid over each other.
  - `Ppu::PixelMixer` chooses between the background and the objects, and `Ppu::Picture` holds the finished colours.
- **The Color has parts of its own**, in `lib/ruby/gbc/cgb/`, which inherit from those above and change only what
  differs. To learn the Color, read them after the others:
  - in both of its modes, `Cgb::Renderer` says when each write counts, `Cgb::FrameTiming` when the CPU reaches each
    memory, and `Cgb::StatInterrupt` what a write to STAT or LYC does. `Cgb::WindowPosition` and `Cgb::PixelQueue` have
    no odd cases of the DMG;
  - only in CGB mode, `Cgb::BackgroundFetcher` reads the attributes of a tile with its number,
    `Cgb::ColourPixelQueue` keeps them with the pixels, `Cgb::ColourObjectReader` takes the palette and the bank of an
    object, `Cgb::ObjectLine` puts the first object of OAM in front, and `Cgb::PixelMixer` has the colours and the
    [priorities](https://gbdev.io/pandocs/Tile_Maps.html#bg-to-obj-priority-in-cgb-mode);
  - `Cgb::PausedPicture` takes the colours or the objects away while the CPU changes its speed;
  - `Cgb::PaletteMemory` is the memory of the colours, for the CPU. It tells the renderer each colour that changes,
    ready for the frame buffer.
- The first picture after the LCD goes on is blank, and so are all while it is off
  ([LCDC.7](https://gbdev.io/pandocs/LCDC.html#lcdc7--lcd-enable)).
- Colours are precomputed into tables when a palette is written, not looked up through registers for each pixel.

### Frame buffer contract

- 160 × 144 Integers, row by row, each a 15-bit colour: bits 0-4 red, 5-9 green, 10-14 blue, as the CGB stores them
  ([LCD Color Palettes](https://gbdev.io/pandocs/Palettes.html#lcd-color-palettes-cgb-only); decision 13).
- `Dmg` turns its 4 shades into such colours through a table given to the console. The default is a neutral grey scale;
  a green one is a matter of changing the table.
- In Non-CGB mode there are three such tables, one for the background and one for each palette of the objects:
  `Cgb::CompatibilityPalettes` chooses them by the title of the game, as the boot ROM does, or by the option
  `--palette`.
- The picture of a menu has the same colours, and is twice as wide and twice as high (`Frontends::Screens::Canvas`).
- Two buffers alternate, so a frontend always gets a whole frame. The one it gets is valid until the next frame ends.
- Turning colours into what the monitor shows is the frontend's job, on the GPU. When the console is a Color, it
  imitates the screen of that one, unless `--no-colour-correction` is given. The greys of the original stay as they
  are, and so do the colours of the pictures that are saved.
- The expected pictures of the test suites use `#555555` and `#AAAAAA` for the middle greys, which 5-bit channels cannot
  represent exactly, so specs map the four shades before comparing. CGB channels expand as `(x << 3) | (x >> 2)`
  ([test ROM notes](https://github.com/c-sp/game-boy-test-roms/blob/master/src/howto/blargg.md)), except in Gambatte's
  pictures, which have [formulas of their own](test-roms.md#the-suites).

## Audio

Nothing happens in the sound at each dot. A channel goes from one step of its wave to the next, tells `Apu::Mixer` the
new level, and leaves out the steps that nobody hears, those at volume 0 (decision 15). `Apu::Sequencer` knows when the
next step of the slow changes comes: the length, the volume and the pitch of a note.

Samples are stereo and 16-bit, the left and the right in turns, 48 000 a second. A frame has about 803.6 of them, so the
count varies from frame to frame. Each one is the average of the level during its time (decision 36):
`Apu::SampleBuffer` is told by how much the level changes at a dot, shares the change between the sample where it
happens and the next by the part of the sample that is left, and adds everything up once, at the end of the frame.

`Apu::Output` puts together what comes after the channels. The converter of a channel gives a level even when nothing
plays, and `Apu::HighPassFilter` takes that constant part out, sample by sample, as a capacitor does in the console.
With no power in any converter the output is 0, and the filter waits.

The channels share code by inheritance: `Apu::Channel` has the notes and their length, `Apu::ChannelWithEnvelope` the
volume of the pulses and of the noise, and each kind adds how its wave goes. Those of the Color, in `Cgb::Sound`, inherit
from those of the DMG and have only what is different, and the model gives the `Apu` the four that it builds.

Two things take their time, and the channel looks for them on the way to a dot: the volume moves in three moments of the
sequencer, and `Apu::Sweep` sees whether the pitch gets too high some dots after it starts to add. On the Color,
`Cgb::Sound::NoiseCounter` says when the noise takes a step. It goes on between notes, but nobody counts one by one: when
a program writes, it sees how many counts there were.

In the window, the sound card is the clock of the game (decision 16). `Frontends::SoundPacing` gives it chunks of 804
samples, the first whole number where a frame fits, and waits when it has two. If the card runs out of samples, which is
heard as a crackle, the gap is counted and shown beside the frames per second. The card has to ask for less than a chunk
at a time, or else raylib fills what is missing with silence and the game is slow: on Linux, `Frontends::SoundLatency`
asks PipeWire and PulseAudio for 4 thousandths of a second. Whoever has another value in `PULSE_LATENCY_MSEC` keeps it.
With no sound card, or when the sound system stops, the clock of the computer gives the pace.

A frame that takes longer than the two chunks last, 33.5 thousandths of a second, is a gap in the sound, and the JIT
compiles inside the frames. Three things keep it short with ZJIT
([benchmarks](benchmarks.md#zjit-without-holes-in-the-sound)): it starts with the first frame, when a game does little;
`Frontends::Jit` gives it 4 thousandths of a second of compilation in each frame; and no method is so large that
compiling it alone is a stall. YJIT gets the same time in each frame, but it starts after the first second, and there
the sound still has a gap.

## Boot and revisions

The console starts in the state the boot ROM leaves, at `$0100`
([Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html#console-state-after-boot-rom-hand-off); decision
11). A model has that state in its module. Where no document gives a value, such as where the picture is, or where the
documents and the consoles disagree, a test ROM decides, and the constant cites it. The models are DMG-CPU C and CPU CGB
E (decision 12), but the moments of the picture of the Color are those of the CPU CGB C, the one that its judges have
(decision 43). RAM, random on the hardware, starts with zeros, so runs are reproducible.

With a boot ROM, the console starts at `$0000` instead, as it is when it is turned on: everything is 0, with the LCD and
the sound off (`Start::TurnedOn`; the other way is `Start::AfterBoot`). `BootRom::Overlay` stands in the place of the
mapper in the bus, and leaves when the program writes to `BANK`, so the reads of a game never go through it. That moment
is the **hand-over**.

The Color is turned on in CGB mode whatever the game is, and its boot ROM chooses the mode in the register `SYS`. If the
game is of the original, `Console` replaces at the hand-over the parts that are not the same in `Cgb::NonCgbMode`: the
renderer, the picture, with the palettes that the boot ROM wrote, and the registers. The memories, the clock and the
place in the frame stay (decision 48). An HDMA that did not end is lost. The rest is for a boot ROM that leaves the
normal speed, the first bank of each memory and no transfer in the serial port, as SameBoy's does.

SameBoy's boot ROMs leave the state that the models describe, registers of the CPU and video RAM included, and a slow
example of `console_spec.rb` compares them when they are in `roms/`. These are the differences, and why:

| What | Without a boot ROM | After SameBoy's | Why |
|---|---|---|---|
| DIV, STAT, LY | as Nintendo's boot ROMs leave them | later or sooner | its animation has another length |
| BGPI, in CGB mode | `$40` | `$C0` | it depends on how the program writes the colours, and Pan Docs does not say it |
| The carry flags, on the DMG | as the checksum of the header leaves them | always on | SameBoy's program does not add the checksum, and writes the usual result |
| High RAM | zeros | what the program kept there | the program uses it for its stack and its variables, and it is random on the hardware |

## Save states

A state is a photograph of the console (plan 34). `Console#snapshot` lets Ruby's own `Marshal` write the parts that run,
which reach all the others, and `Console#restore` puts others in their place. Three things follow for the code of the
core:

- **No part may hold a block, a lambda or an open file**, because `Marshal` cannot write them. A part that has to tell
  something to another holds that other one.
- **Nobody outside the console may hold one of its parts** from one frame to the next. Ask the console again:
  `Console#real_time_clock` gives another object after a state is loaded.
- **The ROM is not in the state.** The mapper lets go of it while the state is written.

`Saves::StateFormat` puts a header before that, and refuses a state of another game, of another console, or of a core
with other classes, variables or constants. So a change of the core may make the states of the user useless, which is
accepted: a state is for going on soon, and the save of the game is for keeping.

## Layout and loading

| Path | Constant |
|---|---|
| `lib/ruby/gbc.rb` | `Ruby::Gbc`: requires every core file, in dependency order |
| `lib/ruby/gbc/<component>.rb`, `<component>/` | the component and what is nested in it |
| `lib/ruby/gbc/frontends/` | frontends; never required by `lib/ruby/gbc.rb` |
| `lib/ruby/gbc/saves.rb`, `saves/` | what stays on the disk between two games; never required by `lib/ruby/gbc.rb` either |
| `lib/ruby/gbc/user_folder.rb`, `data_folder.rb`, `config_folder.rb` | the folders of the user's files; never required by `lib/ruby/gbc.rb` either |
| `lib/ruby/gbc/command_line.rb`, `exe/ruby-gbc` | the command line, which loads the core and the frontends; the program only calls it |
| `bench/`, `rakelib/` | benchmarks, and rake tasks with the classes that only they use (plan 00 on) |
| `bench/cpu_benchmark/`, `bench/frame_benchmark/` | `CpuBenchmark` measures the CPU alone, and `FrameBenchmark` whole frames of games, compares two commits and profiles; `BenchmarkTools` is what they share ([benchmarks](benchmarks.md)) |
| `bench/spinel_benchmark/`, `spinel/` | `SpinelBenchmark` fetches Spinel, compiles with it and runs what it compiled; `spinel/` has the programs that it compiles, the types that it is told and the workarounds for its defects ([Spinel](spinel.md)) |
| `spec/support/` | test tooling: suites, runners, readers; not shipped |
| `spec/support/test_roms/` | `TestRoms`: fetching the test ROMs, CPU cases and logs of `spec/fixtures/test_roms.yml` ([test ROMs](test-roms.md)) |
| `spec/support/test_roms/rom_run.rb`, `log_comparison.rb` | `TestRoms::RomRun` runs a ROM until it says whether it passed; `TestRoms::LogComparison` compares the CPU with a reference log ([test ROMs](test-roms.md)) |
| `spec/support/test_roms/picture_comparison.rb`, `rom_family.rb` | `TestRoms::PictureComparison` compares the screen with the picture that a suite expects; `TestRoms::RomFamily` runs many ROMs with names that start alike ([test ROMs](test-roms.md)) |
| `spec/support/test_roms/report.rb`, `gambatte_run.rb`, `screen_text.rb` | `TestRoms::Report` counts how many ROMs of each group pass; `TestRoms::GambatteRun` compares what a ROM of Gambatte shows, digits or a sound, with the name of its file; `TestRoms::ScreenText` reads the digits ([test ROMs](test-roms.md)) |
| `spec/support/video_memory_image.rb`, `drawing_paths.rb`, `random_pictures.rb` | `VideoMemoryImage` builds a video RAM from a few tiles; `DrawingPaths` and `RandomPictures` draw the same lines by the two paths and give the differences |
| `spec/support/sm83_cases.rb` | `Sm83Cases`: the sm83 cases run on the CPU, over `FlatBus`, a memory with no ranges ([test ROMs](test-roms.md)) |
| `spec/support/written_text.rb` | `WrittenText` reads the letters of a menu from its picture |
| `spec/support/required_files.rb` | `RequiredFiles`: the tags `test_rom:` and `local_rom:`, which make an example pending when its files are missing |

- **The path follows the constant**: `Ruby::Gbc::Cartridge::Header` is `lib/ruby/gbc/cartridge/header.rb`.
- **Explicit `require_relative`, no autoloader, no metaprogramming in the core**, so that Spinel can compile it (plan
  38).
- No file or namespace is created ahead of its first behaviour.

## Hot paths

A **hot path** is anything called per CPU instruction, bus access, PPU dot or APU step: `Cpu#step` and the instructions,
`Bus`, the mappers' reads and writes, the renderer, the APU's runs, and the loop in `Console` around them. Loading a
ROM, the command line, frontends (once per frame) and specs are not.

Rules on hot paths, all from [`inherited-findings.md`](inherited-findings.md):

- Integers only, wrapped with named masks. Preallocated arrays; no allocation per cycle or per instruction. One
  exception: `Ppu::PixelMixer` keeps, for each palette that the background had, the colours of the rows of a tile that
  came with it. In 100 seconds of the three games of the user that was 6 to 11 palettes, of 512 KiB each. A program that
  goes through all the 256 would take 128 MiB.
- Flag tests are inline operators, `(value & FLAG) != 0`, not `anybits?`.
- In the drawing of the picture, comparisons with 0 are `> 0` and `< 0`, not `positive?` and `negative?`. It was
  measured only there.
- No `define_method`, `method_missing`, `send`, `instance_variable_get`, and no exceptions for control flow.
- No shift by a varying amount: multiply by a power of two from a table, then shift by a constant.
- A long catch-up loop calls a method per step instead of holding the body.
- No value changes class after boot: "never" is a large Integer, not `Float::INFINITY` or `nil`.
- No `!=` between `true` and `false`, which is a call for YJIT, while `==` is not. Return early if they are equal
  ([benchmarks](benchmarks.md#the-color-plan-32)).
- **The first console of the program is not the one that plays**, if it may go back to a state. Ruby learns how many
  variables the objects of a class have from the first one, which keeps its own outside itself; the next ones have them
  inside. YJIT compiles for what it sees, and a game whose objects changed from one to the other ran 18% to 26% slower
  ([benchmarks](benchmarks.md#after-a-state-is-loaded-plan-34)). `Saves::StateFormat` builds a console for another
  reason, so it is built first.
- **No giant methods.** A JIT compiles a method whole, and the game waits. The table of 256 instructions in a single one
  took more than a tenth of a second under ZJIT; with a method for each of its 16 rows, the longest
  compilation of Pokémon Crystal takes 3.5 thousandths ([benchmarks](benchmarks.md#zjit-without-holes-in-the-sound)).

One more rule is about running the code, not writing it. **The driver turns the JIT on**, and never Ruby: ZJIT with the
first frame of the game, and YJIT after 60 interpreted ones. With YJIT, a method that reads a constant, and that is
called for the first time by code already compiled, may stay interpreted for good; with the JIT on from the start, the
CPU was three times slower ([benchmarks](benchmarks.md#the-jit-starts-late)). `Frontends::Jit` knows when each one
starts.

## Readability

The code mirrors hardware but must read like prose to someone who does not know the Game Boy. The rules apply to
production code and specs alike.

- No single-letter or meaningless names, block parameters included. The SM83's registers are `accumulator` and
  `register_b`, not `a` and `b`.
- No abbreviations, except **documented hardware names** (`Cpu`, `Ppu`, `Oam`, `LCDC`), each expanded in the
  [glossary](GLOSSARY.md#hardware-terms). Standard computing acronyms are allowed on the same terms.
- Register names follow Pan Docs, whose current names (`AUD1SWEEP`) differ from the historical ones (`NR10`); the
  glossary lists both.
- Named methods over operator-like ones: `first.intersection(second)` over `first & second`.
- Off hot paths, flag tests use `anybits?`, `allbits?` or `nobits?`, and other bit arithmetic goes through helpers with
  intention-revealing names in `Ruby::Gbc::Bits`.
- On hot paths bit operations are inline, with named constants, and the line ends with a tag that names the intent:
  `value & BYTE_MASK # glossary: wrap-to-byte`. Each tag is an entry of the [glossary](GLOSSARY.md#bit-operations).
- Masks, flags, addresses and other magic numbers are named constants whose comment cites their source.
- Memory sizes are in bytes and written as the documentation gives them: `8 * KIBIBYTE`, not `8_192`.
- Small methods with revealing names over comments that explain a block.

## Known gaps

Hardware behaviour deliberately not modelled, each with its source and the plan that revisits it. Some are known in
advance.

| Gap | Source | Revisit in |
|---|---|---|
| Mealybug's pictures are labelled DMG-blob, DMG-CPU B, CPU CGB C and CPU CGB D, none of them our revisions | [Mealybug](https://github.com/mattcurrie/mealybug-tearoom-tests/tree/master/expected) | plans 14 and 26 |
| A ROM with a wrong header checksum, or with the bottom half of the logo wrong on `Dmg`, is loaded; the console locks up | [Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html) | not planned (plan 01, decisions 1 and 4) |
| MMM01 cartridges, collections of games, have their real header in the last 32 KiB of the ROM; we read the first game's, at `$0100` | [MMM01](https://gbdev.io/pandocs/MMM01.html) | backlog |
| The copy that a game reads from the clock of the MBC3 changes when it writes `$00` and then `$01`, as the documentation says; SameBoy and a newer Gambatte change it at any write, and no test ROM tells which is right | [MBC3](https://gbdev.io/pandocs/MBC3.html#6000-7fff---latch-clock-data-write-only) | not planned (plan 30, decision 6) |
| The motor that some MBC5 cartridges have does nothing | [MBC5](https://gbdev.io/pandocs/MBC5.html#rumble) | not planned |
| Cartridges with RAM and no mapper (types `$08` and `$09`) get 8 KiB of it; how they really behave is unknown, and no licensed game uses them | [Cartridge type](https://gbdev.io/pandocs/The_Cartridge_Header.html#0147--cartridge-type) | not planned (plan 02, decision 3) |
| A read that nothing answers in the cartridge gives `$FF`; on the hardware, bits that were 0 just before may still be read as 0 | [gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf), 3.1 | not planned (plan 02) |
| While the console is in `STOP`, DIV, the timer and the serial port stand still, but the PPU and the OAM DMA go on, though the hardware stops all its clocks. It wakes up in no time, and SameBoy takes 2 machine cycles more. No licensed game stops a DMG. The sources disagree on how long the second byte takes: gb-opcodes gives 1 machine cycle to the whole instruction, and SameBoy, which we follow, 2, with a note that nobody verified it | [Using the STOP Instruction](https://gbdev.io/pandocs/Reducing_Power_Consumption.html), [Timer](https://gbdev.io/pandocs/Timer_and_Divider_Registers.html), [SameBoy](https://github.com/LIJI32/SameBoy/blob/master/Core/sm83_cpu.c) | not planned |
| The joypad interrupt is requested when the first button is pressed, and not for another while it is held, as Pan Docs and TCAGBD say. SameBoy requests it for any wire that goes low, and no test ROM that we found judges it | [Interrupt Sources](https://gbdev.io/pandocs/Interrupt_Sources.html#int-60--joypad-interrupt), [TCAGBD](https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf) 7.3, [SameBoy](https://github.com/LIJI32/SameBoy/blob/master/Core/joypad.c), GB_update_joyp | not planned (plan 15, decision 4) |
| A write to SC in the second half of a bit starts the transfer again without moving that bit; SameBoy moves it first. No test ROM that we found judges it | [SameBoy](https://github.com/LIJI32/SameBoy/blob/master/Core/memory.c), GB_IO_SC | link cable, backlog |
| When the type and the RAM size of a header contradict each other, the type decides: RAM with no size is 8 KiB, and a size with no RAM is ignored. SameBoy goes by the size in both cases | [Cartridge header](https://gbdev.io/pandocs/The_Cartridge_Header.html#0149--ram-size), [SameBoy](https://github.com/LIJI32/SameBoy/blob/master/Core/mbc.c) | not planned (plan 08, decision 3) |
| The PPU reads the bytes that an OAM DMA is copying if one runs in mode 3; ours reads the finished table | [OAM DMA](https://gbdev.io/pandocs/OAM_DMA_Transfer.html) | not planned: in a prototype it did not change `strikethrough`, the only ROM that shows it (plan 14, decision 6) |
| A write to IF, or a HALT, in the very machine cycle in which mode 0 starts: some of Gambatte's `halt` and `irq_precedence` ROMs differ by one machine cycle | [SameBoy](https://github.com/LIJI32/SameBoy/blob/master/Core/sm83_cpu.c) | not planned (plan 14, decision 5) |
| Three pixels of Mealybug's `m3_lcdc_win_en_change_multiple_wx`, which moves the window and turns it on and off in each line | [Mealybug](https://github.com/mattcurrie/mealybug-tearoom-tests) | not planned |
| A halted CPU stops the OAM DMA, and what the PPU finds in OAM meanwhile differs from unit to unit; ours finds nothing | [SameBoy](https://github.com/LIJI32/SameBoy/blob/master/Core/display.c), add_object_from_index | not planned |
| A volume written during a note ("zombie mode") follows the common rules; DMG units differ among themselves | [Audio details](https://gbdev.io/pandocs/Audio_details.html#obscure-behavior) | not planned |
| A note that starts with a sweep pace of 0 goes on counting its 8 ticks, and a pace written later is used at the end of them, or at once if they are over at that moment. If the shift was 0 too, the first step takes the period to 0. That is as in SameBoy. Pan Docs says that such a sweep does nothing until the next note, and on another page that the count starts again as soon as the pace is written. No test ROM that we found judges it | [Audio details](https://gbdev.io/pandocs/Audio_details.html#obscure-behavior), [Audio Registers](https://gbdev.io/pandocs/Audio_Registers.html#ff10--aud1sweep-channel-1-sweep), [SameBoy](https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c), trigger_sweep_calculation | not planned |
| On the DMG, the clock of the noise starts again with each note, and its first step comes a whole period later. A write to the period can only bring the next step nearer. On the hardware, and on our Color, the clock goes on between notes, and the DMG has odd cases of some dots. No test ROM that we found judges it | [SameBoy](https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c), prepare_noise_start | not planned (plan 22, decision 4) |
| When a new note damages the wave of the third channel, ours copies the bytes as Pan Docs says. SameBoy also changes the first byte of a block before the copy, from what it measured in some consoles; Blargg's ROM passes both ways. And after a note ends by its length, SameBoy goes on changing the byte that the channel holds | [Audio details](https://gbdev.io/pandocs/Audio_details.html#obscure-behavior), [SameBoy](https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c), GB_IO_NR34 | not planned |
| The DMG's OAM corruption bug | [OAM Corruption Bug](https://gbdev.io/pandocs/OAM_Corruption_Bug.html) | backlog |
| After a change of speed, the sound is a dot or two away from the console's: 24 of Gambatte's `speedchange` ROMs, and AGE's `spsw-ch2-lc-delay`, differ. No single correction makes them pass | [Gambatte](https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests/speedchange), [AGE](https://github.com/c-sp/age-test-roms) | not planned (plan 31, decision 6) |
| The sound of the Color is that of the CPU CGB E, in which a new note may take the wave a step ahead. 21 of Gambatte's 161 `sound` ROMs for the Color, which is a CPU CGB C, hear the difference, and 7 of SameSuite's are for other revisions. With the rule turned off, 159 of Gambatte's pass. The 2 others, `ch1_init_reset_sweep_counter_timing_10` and `ch1_duty0_pos6_to_pos7_timing_ds_6`, are real gaps | [SameBoy](https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c), GB_IO_NR14, [SameSuite](https://github.com/LIJI32/SameSuite) | not planned (plan 31, decisions 1 and 4) |
| On the Color, a write to the period of the noise in some dots leaves numbers in the shift register that SameBoy found to vary from console to console, and even from time to time. Ours only takes the step, or not | [SameBoy](https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c), GB_IO_NR43 | not planned (plan 31, decision 7) |
| A write to the sweep while its sum is on the way, with a shift that was 0, may bring the end of the sum nearer: on the DMG, and on the Color at double speed or in some dots after the start of a note. Ours only stops the sum and lets it go on. SameBoy calls it a glitch that is not fully understood, and no test ROM that we found judges it | [SameBoy](https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c), nr10_write_glitch | not planned |
| On the Color at double speed, the volume of a note moves one machine cycle after the step of the sequencer, and ours moves with it | [SameBoy](https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c), pending_envelope_tick | not planned |
| If a program changes the speed with an interrupt pending and interrupts enabled, the CPU "glitches" in a way that is not always the same; ours changes the speed and answers the interrupt | [Using the STOP Instruction](https://gbdev.io/pandocs/Reducing_Power_Consumption.html) | not planned |
| RP, the register of the infrared port, never says that a signal comes, not even our own. Its bit 4 reads 1, as Pan Docs says, though SameBoy reads 0 there in our revision | [Infrared port](https://gbdev.io/pandocs/CGB_Registers.html#ff56--rp-cgb-mode-only-infrared-communications-port), [SameBoy](https://github.com/LIJI32/SameBoy/blob/master/Core/memory.c), GB_IO_RP | not planned |
| On the Color, 24 of Gambatte's 400 `oamdma` ROMs read the addresses after OAM, or `$FF01`, as the CPU CGB C gives them; ours are those of the E | [Pan Docs](https://gbdev.io/pandocs/Memory_Map.html#fea0feff-range), [Gambatte](https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests/oamdma) | not planned |
| TIMA goes on for 4 values of the system counter before a change of speed takes it back to 0, as in the CPU CGB C. AGE's `spsw-tima-cgbE` says that the E, which is our console, does something else | [AGE](https://github.com/c-sp/age-test-roms), [Gambatte](https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests/speedchange) | not planned: the 43 ROMs of Gambatte and `spsw-tima-cgbBC` judge the C |
| On the Color, a request that comes while the CPU answers another is discarded one machine cycle sooner. Gambatte's `tc00_irq_late_retrigger_2` and `start_wait_trigger_int8_read_if_2` see it | [Gambatte](https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests/tima) | not planned |
| The picture of the Color is that of the CPU CGB C, and not of the E. SameBoy changes LY, compares it with LYC and reads the bytes of a tile at other moments from the revision D on. 6 of the ROMs of the older Mooneye for the Color, and 10 of Mealybug's 20 pictures of the revision D, see it | [SameBoy](https://github.com/LIJI32/SameBoy/blob/master/Core/display.c), [Mealybug](https://github.com/mattcurrie/mealybug-tearoom-tests), the older Mooneye | not planned (plan 26, decision 2) |
| On the Color, a window turned off, or a WX or WY written, in the very dots in which the window starts: 30 of Gambatte's 255 `window` ROMs differ, half of them at double speed | [Gambatte](https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests/window) | not planned |
| On the Color, with WX = 166, the interrupt of mode 0 comes as soon as the window starts in the last column, and ours when the line ends, some dots later: 3 of Gambatte's `window` ROMs, 2 of `m0enable` and 1 of `sprites` differ. 4 of them passed before the window started there, and the pictures say that it does | [SameBoy](https://github.com/LIJI32/SameBoy/blob/master/Core/display.c), wx_166_interrupt_glitch, [Gambatte](https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests) | not planned |
| In Non-CGB mode, what a program writes to BGPD and OBPD is lost, as in SameBoy. Pan Docs says that it counts, but that the index does not move on. No test ROM tells who is right | [Pan Docs](https://gbdev.io/pandocs/Palettes.html), [SameBoy](https://github.com/LIJI32/SameBoy/blob/master/Core/memory.c) | not planned (plan 27, decision 5) |
| On the Color, a write to LYC or to STAT in the machine cycle in which its source starts or ends: 6 of Gambatte's ROMs in `lycEnable`, `m1`, `m2enable` and `miscmstatirq` differ. So do some 30 more there and in `m0enable` and `lcd_offset`, at double speed or after a change of speed, when the CPU looks in dots that are not multiples of 4. 7 of them all passed before the interrupt of LYC came a dot later, which made 41 others pass | [Gambatte](https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests) | not planned |
| On the Color, a change of the size of the objects, of the tiles, of the scroll or of the window right while an object is read: 3 of Mealybug's 27 pictures of the revision C differ by 8 to 15 pixels, and 4 of Gambatte's `bgtiledata`, 2 of `sprites` and 1 of `scx_during_m3` | [Mealybug](https://github.com/mattcurrie/mealybug-tearoom-tests), [Gambatte](https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests) | not planned |
| When an OAM DMA runs during a copy to video RAM, the place in OAM whose turn it was should keep what it had, and gets its byte. No test ROM that we found sees it. After a change of speed too, the byte that the OAM DMA is at is two away from the console's, as Gambatte's `hdma_transition_speedchange_oamdma` shows | [Gambatte](https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests/dma) | not planned (plan 29, decision 6) |
| After a program gives an HDMA up, `VDMA_LEN` says the length that the program wrote, as in SameBoy and Gambatte. Pan Docs says that it is how many blocks were left. No test ROM that we found judges it | [Pan Docs](https://gbdev.io/pandocs/VDMA.html), [SameBoy](https://github.com/LIJI32/SameBoy/blob/master/Core/memory.c), GB_IO_HDMA5 | not planned (plan 29, decision 8) |
| Super Game Boy commands, link cable, infrared | [Pan Docs](https://gbdev.io/pandocs/) | backlog |

## Concurrency

No threads and no Ractors in the core: the parts are coupled at cycle granularity (decision 20).

## Decisions log

"Settled" decisions were approved with the kickoff on 2026-12-23. A hypothesis is a decision whose evidence comes from
the plan in the last column.

| # | Decision | Reason | Status |
|---|---|---|---|
| 1 | One emulator with two models, `Dmg` first and then `Cgb`; a DMG game runs on `Dmg` by default and on `Cgb` by option | The Color extends the original, and both are worth studying; suites exist for each | settled |
| 2 | The Game Boy's documentation is the truth; from ruby-nes only what agrees with it is reused | The two consoles differ; forcing a NES idea would build the wrong machine | settled |
| 3 | Memory is an `Array` of Integer | Faster than `String` and `IO::Buffer` under YJIT | inherited |
| 4 | One boolean instance variable per CPU flag, composed into F only when needed | About +5% under YJIT | inherited |
| 5 | Opcode dispatch is a `case` on the high nibble, which calls the method of the row, with a `case` for its columns | Two levels gave +21% under YJIT over a single `case`. In one method the table stopped the game for more than a tenth of a second when ZJIT compiled it | inherited; a method for each row since 40 |
| 6 | The clock advances at every bus access, before it; components catch up lazily | Exact access times without running every component every cycle | place of the clock settled in 09; hypothesis on the end of the cycle (06, 07, 14) |
| 7 | Deadlines for events, and interrupts pushed to one controller | The CPU runs undisturbed between events | settled; the nearest one kept in one number since 09 |
| 8 | Reading LY or STAT computes the position without drawing, but for STAT near the end of a line | Polling loops would otherwise cut every line into short runs | settled, 10, 11 and 14 |
| 9 | Models are composed at construction, and once more if a boot ROM changes the mode (48); no model test on hot paths | No cost per cycle, and each difference has a place of its own | settled |
| 10 | Flag tests on hot paths are inline operators | `anybits?` is a C call: 23% of a frame in ruby-nes | inherited |
| 11 | Start from the documented post-boot state; boot ROMs are optional | Nothing copyrighted needed, and runs start at the game | settled |
| 12 | Revisions: DMG-CPU C and CPU CGB E | The revisions most test suites were verified on | settled |
| 13 | The frame buffer holds 15-bit colours for both models | One contract, one frontend path | settled |
| 14 | Pixels are drawn a tile at a time, with a dot-by-dot path for the rest | -15% and then -27% per frame in ruby-nes; here -33% of the time of drawing, under YJIT | settled, 11 |
| 15 | The APU advances over quiet stretches; muted channels never cut them | -18% per frame in ruby-nes | inherited, 21 |
| 16 | raylib is the window, paced by the audio, with colours converted on the GPU | Installs with the bundle; 3.2 to 0.8 ms per presented frame | settled, 18 and 23 |
| 17 | The exact model is the default; a shortcut exists only as an optional fast mode the user approves | The study is about the hardware | settled |
| 18 | Digests cover every frame and every sample of a run | ruby-nes hashed only the last frame, which hides an error in between | settled; frames since 16 |
| 19 | The test tooling reads ZIP with `rubyzip` and PNG with `chunky_png`, both development dependencies only | Two mature gems, with no dependencies of their own, instead of two readers to write and maintain; the shipped gem does not need them | settled, 00 and 11 |
| 20 | No threads or Ractors in the core | Message passing would cost more than it saves | inherited |
| 21 | Real time is 59.73 frames per second | The Game Boy's rate, not 60 | settled |
| 22 | Banked memory is read through a table of window offsets | One read path for every mapper; about 3% in ruby-nes | inherited, 08 |
| 23 | A register pair is two 8-bit variables, combined when it is needed | Most loads use one half, and the code reads as the opcode table; pairs of 16 bits gave +3% under YJIT and lost in the others | settled, 09 |
| 24 | An instruction starts by reading its own opcode, though the hardware reads it while the previous one ends | The same accesses on the same cycles, and simpler; interrupts may need more | settled, interrupts in 06 |
| 25 | An undefined opcode locks the CPU up, which is a state to ask about and not an error; time goes on | It is what the console does, and one test suite ends that way on purpose | settled |
| 26 | The `$CB` table has two levels and 256 lines, like the main one, with a method for each row, and is not decoded by fields | It is compared with the published table line by line, and the shape is the one that ran best; by fields it is no faster | settled, 09; the rows, 40 |
| 27 | `STOP` has 2 bytes, as Pan Docs, gb-opcodes and SameBoy say, though the sm83 cases say 1, so the file `10.json` is not run | The documentation is the truth, and the cases come from another emulator | settled; 1 byte with an interrupt pending, since 06 |
| 28 | The call of an interrupt's handler pushes the program counter on its fourth and fifth machine cycles, and chooses the interrupt between them | Pan Docs' list of the 5 cycles is a presumption; the notes that it links and SameBoy agree on the order, `ie_push` judges the first push, and no ROM the second | settled |
| 29 | `HALT` ends in no time of its own | A Mooneye test verified on the DMG says so for VBlank. TCAGBD's extra 4 clocks are right for the timer, and decision 31 explains them | settled (10) |
| 30 | The system counter is a component of its own, and tells those that watch its bits when a program resets it | The timer, the serial port and the sound share it | settled |
| 31 | A CPU that runs sees the interrupts requested until the end of the next fetch; one at rest, those requested until the middle of its machine cycle on the DMG, and until its end on the Color | Mooneye's `rapid_toggle`, Gambatte's `tima` and GBMicrotest's `int_timer` ROMs measure it for the timer; Mooneye's `halt_ime1_timing2-GS` and GBMicrotest's `int_*_halt` for the PPU. SameBoy has the difference of the Color, and Gambatte's `halt` judges it | settled; the Color since 26 |
| 32 | The program turns the JIT on: ZJIT with the first frame of a game, with 4 thousandths of a second to compile in each frame, or YJIT after 60 frames | ZJIT is the faster since Ruby 4.1, and started like this it leaves no more gaps in the sound of the reference games than YJIT. YJIT from the start made the CPU alone about three times slower, on Ruby 4.0.10 | ZJIT is the default since 40; YJIT was, from 09 to 39 |
| 33 | The wire of the STAT interrupt is computed from the position and the registers, and looked at only when a selected source starts to hold | Nothing has to run at each dot, and a frame with no source selected costs one event | settled (10) |
| 34 | The renderer says when mode 3 ends, and no formula does | A formula would repeat all that delays a pixel, and every write in the middle of a line would change it | settled, 14 |
| 35 | The console gives out a copy of the RAM with a battery, and takes one back; it knows nothing of files | The core stays without the disk, and a run with no window is always the same | settled, 20 |
| 36 | A sample is the average of the sound during its time, computed from the changes of level | The work is done per change and not per sample, and notes too high for the samples do not turn into false low ones | settled, 21 |
| 37 | The filter of the output works on the samples, with floating-point numbers, and not on the changes of level | It is the code of the documentation, and needs two multiplications per sample | settled, 22 |
| 38 | The driver hands each frontend the sound of a frame, and then its picture | The headless one makes a digest of it, and the window plays it | settled, 22 |
| 39 | The samples go to the sound card in chunks of 804, and two of them wait at most | A frame fits in one, so the picture never waits twice, and what is heard is some 50 thousandths of a second late | settled, 23 |
| 40 | Everything up to the next event of a line is drawn at once, in `LineDrawer::Leaps`, and the hardware is described only in `LineDrawer` | The games run 31% to 85% faster with this and the other changes of the plan, and who wants to learn the hardware does not have to read them | settled, 24 |
| 41 | A model is a module with the same names as the others, and the parts read it when they are built | A class of each part for each model would repeat what is equal, and a value or a table is enough for what differs | settled, 25 |
| 42 | What the picture of the Color does in another way is a class that inherits from the DMG's, and the model builds the parts | The DMG's parts stay as they were and as fast, no part asks which console it is in, and each class of the Color reads as the list of its differences | settled, 26 |
| 43 | The moments of the picture of the Color are those of the CPU CGB C, though the console is a CPU CGB E | The judges are of that revision: Gambatte's ROMs for the Color and most of Mealybug's pictures | settled, 26 |
| 44 | A change of speed is told once to each part that follows the CPU, which keeps its own numbers for each speed; no part asks for the speed at an access | The parts that both consoles share cost the same as before, and the numbers of a speed are together in a table | settled, 28 |
| 45 | The CPU can hold an opcode that it has read and not run, and only a copy to video RAM and the defect of `HALT` make it do so | Elsewhere an instruction still starts by reading its opcode, so the hot path is the same, and the two odd cases became one | settled, 29 |
| 46 | The clock of a cartridge counts the time of the game; the calendar comes in only outside the core, when a save is loaded or written, and in a window at each frame, to give the clock the time that the game lost | A run with no window gives the same pictures on any day, and the core still knows nothing of files or of the computer | settled, 30; the frames of a window, after M8 |
| 47 | The channels of the Color are those of the CPU CGB E, though the moments of its picture are those of the C | It is our console, SameSuite judges it dot by dot, and Gambatte's ROMs for the C differ only where SameBoy says that the two do | settled, 31 |
| 48 | A boot ROM stands in the place of the mapper until it unmaps itself. If it chooses the mode of a game of the original, the console replaces the parts that are not the same in it, once | No part asks for the mode, and what the boot ROM leaves is kept, the colours chosen with the buttons too. A game of the original on the Color is 11% to 12% slower after the logo ([benchmarks](benchmarks.md#after-the-logo-plan-33)); the others are as fast. Two consoles, one for the logo and another for the game, would lose it | settled, 33 |
| 49 | A state is what `Marshal` makes of the parts that run, without the ROM, after a header that is checked first; it is only good for a core with the same classes, variables and constants | It is whole and exact with no code in the parts, and a form of our own would need some in each; the price is that a new version may refuse old states | settled, 34 |
| 50 | When a state is loaded, the clock of the cartridge receives the time that passed since it was saved, and the save of the game follows the state | The battery keeps the clock going whatever is played, and a RAM that is not that of the moment would confuse the game | settled, 34 |
| 51 | The controls ask devices for `held?(name)` and `pressed?(name)`, and everything that a device has is a name, the sides of a stick too | A gamepad came in with no change in who asks, and the file can give any action to any of them | settled, 35 |
| 52 | The config file is read as the nodes of YAML, and not as objects, and a mistake stops the program before the window opens | Only the nodes know their lines; to play with other keys than those asked for is harder to understand than a sentence | settled, 35 |
| 53 | A menu is a picture in the colours of the console (its size is in decision 63), and is driven by its eight buttons | It takes the same way to the window as a game, so the gamepad and the config file work in it, and its specs read the text from the picture, with no window | settled, 36 |
| 54 | One window lasts the whole session, and goes between a menu and a game; each game has a console of its own | Nothing flashes on the screen, and nothing of a game is left for the next. The second game is slower if it plays on the other console, and still much faster than it needs ([benchmarks](benchmarks.md#a-second-game-in-the-same-window-plan-36)) | settled, 36 |
| 55 | A preview is the game itself, on the console that the options choose, from a state that is made the first time | No pictures to look for or to keep, and it costs no code but the search for the moment; the price is a tenth of a second when it starts | settled, 36 |
| 56 | The menu of a game stands between the driver and the window, as a frontend that says it is paused | The driver, the console and their hot path do not know that there is a menu, and nothing is asked of them for it | settled, 37 |
| 57 | To start a game again builds another console, after the save is written | A console is turned off and on the same way, and no part needs to know how to go back to its start | settled, 37 |
| 58 | The program writes the whole config file again, with only what is not as in the defaults, and keeps the one written by hand beside it | YAML has no way to keep the comments, and a second file would leave two places to look. What nobody chose may get better defaults later | settled, 41 |
| 59 | The volume is applied by the sound card, and not to the samples | No work in Ruby for each sample, and the WAV files and the digests do not depend on it | settled, 41 |
| 60 | An entry of the menu may open a screen, which the menu knows only by what it answers, such as `choice` and `picture` | The menu did not grow with the slots, the settings and the controls, and a new screen does not touch it | settled, 41 |
| 61 | The picture is placed in the window by the size that the window has in each frame, and not by the one that was asked for | The system has the last word: a full monitor, or a desktop that puts the windows side by side, ignores what was asked | settled, 42 |
| 62 | Each desktop has its own way to keep the monitor on, with the same three messages, and one that fails is replaced by one that does nothing | A game does not stop because the monitor may turn off, and a new desktop is a new class | settled, 42 |
| 63 | The picture of a menu has 320 × 288 pixels, twice that of the console in each direction, and a texture of its own in the window | The names of the files fit, a preview has its true size, and the shape is the same, so nothing moves when a menu opens over a game | settled, 43 |

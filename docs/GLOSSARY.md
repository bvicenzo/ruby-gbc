# Glossary

Acronyms, hardware terms and bit-operation tags used in the code and the documents. A new term gets its entry in the
change that introduces it. For an introduction in prose, read [`how-a-game-boy-works.md`](how-a-game-boy-works.md).

## Hardware terms

| Term | Meaning | Source |
|---|---|---|
| APU | Audio Processing Unit, the sound hardware | [Audio](https://gbdev.io/pandocs/Audio.html) |
| Attributes, of a tile | a byte beside each tile of a tile map of the Color: its palette, its bank of video RAM, whether it is mirrored, and whether it stands in front of the objects | [Tile Maps](https://gbdev.io/pandocs/Tile_Maps.html#bg-map-attributes-cgb-mode-only) |
| Background (BG) | the scrolling layer made of tiles picked by a tile map | [Tile Maps](https://gbdev.io/pandocs/Tile_Maps.html) |
| Bank | a slice of a memory too large to be visible at once, swapped into a fixed window of addresses | [MBCs](https://gbdev.io/pandocs/MBCs.html) |
| BANK | the register at `$FF50`, with which the boot ROM unmaps itself | [gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf), 8.1 |
| Battery, rumble, sensor | what a cartridge may have besides its memory: a battery that keeps the RAM alive, a motor that shakes the console, and a sensor of its movement | [Cartridge type](https://gbdev.io/pandocs/The_Cartridge_Header.html#0147--cartridge-type) |
| BCD | binary-coded decimal: a byte that holds two decimal digits, one in each half, so `$42` stands for 42; scores are often kept this way | [RGBDS gbz80(7)](https://rgbds.gbdev.io/docs/gbz80.7) |
| BGP, OBP0, OBP1 | the DMG's background palette and its two object palettes | [Palettes](https://gbdev.io/pandocs/Palettes.html) |
| BGPI, BGPD, OBPI, OBPD | the CGB's registers of the palette memories: the place where to write, and the byte there, for the background and for the objects. BCPS, BCPD, OCPS and OCPD are older names of them | [Palettes](https://gbdev.io/pandocs/Palettes.html#lcd-color-palettes-cgb-only) |
| Block, of a VRAM DMA | the 16 bytes that are copied together, which are one tile | [VDMA](https://gbdev.io/pandocs/VDMA.html) |
| Boot ROM | the program inside the console that runs before the cartridge | [Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html) |
| Call, return | a jump that leaves on the stack the address to come back to, and the jump back to it: `CALL` and `RET`. `RST`, restart, is a call to one of 8 fixed addresses, in a single byte, and `RETI` is a return that also enables the interrupts | [gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf), 7.7 |
| `Cgb` (CGB) | the Game Boy Color, by its hardware name | [Specifications](https://gbdev.io/pandocs/Specifications.html) |
| CGB Mode, Non-CGB Mode | the Color with its extras on, or behaving like the original for a game that does not declare support | [CGB Registers](https://gbdev.io/pandocs/CGB_Registers.html) |
| Channel | one of the four instruments of the sound; also one of the three parts of a colour: red, green or blue | [Audio](https://gbdev.io/pandocs/Audio.html) |
| Colour correction | changing the colours of a game so that a monitor shows them as the screen of the Color would | [Palettes](https://gbdev.io/pandocs/Palettes.html#rgb-translation-by-cgbs) |
| Compatibility palettes | the colours that the boot ROM of the Color gives to a game of the original, chosen by its title or by the buttons held when the console is turned on | [Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html#compatibility-palettes) |
| Conflict, of the OAM DMA | an access of the CPU to the wires that the DMA is using; it never gets to the memory | [OAM DMA](https://gbdev.io/pandocs/OAM_DMA_Transfer.html#oam-dma-bus-conflicts) |
| Contact bounce | the metal of a button that touches and lets go some times when it is pressed; we do not imitate it | [Joypad Input](https://gbdev.io/pandocs/Joypad_Input.html) |
| CRAM | the CGB's palette memory | [Palettes](https://gbdev.io/pandocs/Palettes.html#lcd-color-palettes-cgb-only) |
| DAA | decimal adjust accumulator: the instruction that corrects a sum or a difference of two BCD numbers, so that the result is BCD too | [RGBDS gbz80(7)](https://rgbds.gbdev.io/docs/gbz80.7) |
| DAC | digital-to-analogue converter; each sound channel has one, and switching it off switches the channel off | [DACs](https://gbdev.io/pandocs/Audio_details.html#dacs) |
| DIV | the visible upper byte of the system counter; writing to it takes the whole counter back to 0 | [Timer](https://gbdev.io/pandocs/Timer_and_Divider_Registers.html) |
| DIV-APU | the counter that clocks the sound's envelopes, lengths and sweep, driven by a bit of DIV | [DIV-APU](https://gbdev.io/pandocs/Audio_details.html#div-apu) |
| `Dmg` (DMG) | the original Game Boy; the letters stand for Dot Matrix Game | [gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf) |
| Dot | the unit of time of this emulator, 1 / 4 194 304 of a second; the PPU outputs at most one pixel per dot | [Rendering](https://gbdev.io/pandocs/Rendering.html) |
| Double speed | the CGB's CPU at twice the clock; the PPU and the sound keep their pace | [SPD](https://gbdev.io/pandocs/CGB_Registers.html) |
| Duty | the part of a pulse wave that is high: 12.5%, 25%, 50% or 75%; it changes the timbre and not the pitch | [Audio Registers](https://gbdev.io/pandocs/Audio_Registers.html#ff11--aud1len-channel-1-length-timer--duty-cycle) |
| Echo RAM | `$E000-$FDFF`, which reads and writes `$C000-$DDFF` | [Memory Map](https://gbdev.io/pandocs/Memory_Map.html#echo-ram) |
| Envelope | the change by itself of the volume of a note, up or down, 64 times a second at most | [Audio Registers](https://gbdev.io/pandocs/Audio_Registers.html#ff12--aud1env-channel-1-volume--envelope) |
| Falling edge | the moment a bit goes from 1 to 0; the timer goes up at each falling edge of one bit of the system counter | [Timer obscure behaviour](https://gbdev.io/pandocs/Timer_Obscure_Behaviour.html) |
| Fetcher | the part of the PPU that reads tiles from video RAM ahead of the pixels, and fills the pixel queue | [Pixel FIFO](https://gbdev.io/pandocs/pixel_fifo.html) |
| FIFO | first in, first out: the queue of pixels waiting to go to the screen | [Pixel FIFO](https://gbdev.io/pandocs/pixel_fifo.html) |
| Fine scroll | the low 3 bits of SCX: the 0 to 7 pixels by which the first tile of a line is cut | [Scrolling](https://gbdev.io/pandocs/Scrolling.html) |
| Flags (F: Z, N, H, C) | the four notes the CPU keeps about its last results: zero, subtraction, half-carry and carry; they are the upper half of the register F | [CPU registers](https://gbdev.io/pandocs/CPU_Registers_and_Flags.html) |
| GDMA, HDMA | the CGB's copies into VRAM: general-purpose (all at once) and HBlank (16 bytes a line) | [VDMA](https://gbdev.io/pandocs/VDMA.html) |
| HALT | the instruction that stops the CPU until an interrupt is pending | [halt](https://gbdev.io/pandocs/halt.html) |
| Hand-over | the moment in which the boot ROM unmaps itself and the game starts | [Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html#console-state-after-boot-rom-hand-off) |
| HBlank | the rest after a line is drawn; mode 0 | [Rendering](https://gbdev.io/pandocs/Rendering.html#ppu-modes) |
| Header | the cartridge's identity card, `$0100-$014F` of its ROM: title, mapper, sizes and Color support | [The Cartridge Header](https://gbdev.io/pandocs/The_Cartridge_Header.html) |
| High-pass filter | takes the constant part out of a sound, as the capacitor of the console's output does; without it, each change of that part would be heard as a pop | [Audio details](https://gbdev.io/pandocs/Audio_details.html#mixer) |
| HRAM | high RAM, `$FF80-$FFFE`, reachable even during OAM DMA | [Memory Map](https://gbdev.io/pandocs/Memory_Map.html) |
| HuC1, HuC3, MMM01, TAMA5, Pocket Camera | rarer mapper chips, by the names in the cartridge type table; none has a plan yet, and they are in the backlog | [Cartridge type](https://gbdev.io/pandocs/The_Cartridge_Header.html#0147--cartridge-type) |
| IE, IF | the registers of enabled and of requested interrupts | [Interrupts](https://gbdev.io/pandocs/Interrupts.html) |
| IME, EI, DI | interrupt master enable, a switch inside the CPU for all the interrupts, and the instructions that turn it on, one instruction late, and off | [Interrupts](https://gbdev.io/pandocs/Interrupts.html) |
| JOYP | the joypad register, `$FF00`; historically P1 | [Joypad Input](https://gbdev.io/pandocs/Joypad_Input.html) |
| Layer | an image drawn over or under another; the DMG has the background, the window over it, and the objects | [Rendering](https://gbdev.io/pandocs/Rendering.html) |
| LCDC | LCD control: what is drawn, and from where | [LCDC](https://gbdev.io/pandocs/LCDC.html) |
| LFSR | linear-feedback shift register: the noise channel's pseudo-random generator | [Audio details](https://gbdev.io/pandocs/Audio_details.html#noise-channel-ch4) |
| Licensee | the publisher of a game, as a code in the header of the cartridge. The boot ROM of the Color chooses colours only for the games of Nintendo | [The Cartridge Header](https://gbdev.io/pandocs/The_Cartridge_Header.html#014b--old-licensee-code) |
| LY, LYC | the line being drawn, and the line to compare it with | [STAT](https://gbdev.io/pandocs/STAT.html) |
| Lock, of a memory | the time in which the PPU uses a memory, and the CPU reads `$FF` there and writes nothing | [Accessing VRAM and OAM](https://gbdev.io/pandocs/Accessing_VRAM_and_OAM.html) |
| Machine cycle (M-cycle) | 4 dots, 2 in double speed: the time of one memory access | [Rendering](https://gbdev.io/pandocs/Rendering.html) |
| Mapper | the chip of a cartridge that decides which bank is seen at each address; the smallest cartridges have none | [MBCs](https://gbdev.io/pandocs/MBCs.html) |
| Matrix, of the buttons | wires in rows and columns, so that a few of them read many buttons: 4 wires for 8 buttons, in two groups | [Joypad Input](https://gbdev.io/pandocs/Joypad_Input.html) |
| MBC | memory bank controller, the mapper chip of a cartridge | [MBCs](https://gbdev.io/pandocs/MBCs.html) |
| MBC30 | a larger version of the MBC3 mapper, with twice as many banks | [MBC3](https://gbdev.io/pandocs/MBC3.html#mbc30) |
| Mode 0-3 | the PPU's states: HBlank, VBlank, object search, drawing | [PPU modes](https://gbdev.io/pandocs/Rendering.html#ppu-modes) |
| Multicart, MBC1M | a cartridge with several games and a menu, whose MBC1 is wired so that a register chooses the game | [MBC1M](https://gbdev.io/pandocs/MBC1.html#mbc1m-1-mib-multi-game-compilation-carts) |
| OAM | object attribute memory: position, tile and flags of the 40 objects | [OAM](https://gbdev.io/pandocs/OAM.html) |
| OAM DMA | the copy of 160 bytes into OAM, started by a write to `$FF46` | [OAM DMA](https://gbdev.io/pandocs/OAM_DMA_Transfer.html) |
| Object (OBJ) | a movable image, what most people call a sprite | [OAM](https://gbdev.io/pandocs/OAM.html) |
| Opcode | the byte that says which instruction to run; `$CB` opens a second table of 256 | [CPU Instruction Set](https://gbdev.io/pandocs/CPU_Instruction_Set.html) |
| Open bus, undriven | a read that nothing answers; on the Game Boy it gives `$FF`, or nearly always | [gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf), 3.1 |
| OPRI | the CGB's register that chooses which object goes on top: the first in OAM, or the leftmost as on the DMG | [CGB Registers](https://gbdev.io/pandocs/CGB_Registers.html#ff6c--opri-cgb-mode-only-object-priority-mode) |
| Overflow, reload | the timer going past `$FF` to `$00`, and taking the value of TMA one machine cycle later | [Timer obscure behaviour](https://gbdev.io/pandocs/Timer_Obscure_Behaviour.html) |
| Panning | which channels are heard on the left, and which on the right | [Audio Registers](https://gbdev.io/pandocs/Audio_Registers.html#ff25--audterm-sound-panning) |
| PC, program counter | the CPU's register with the address of the next byte to run | [CPU registers](https://gbdev.io/pandocs/CPU_Registers_and_Flags.html) |
| Penalty, of mode 3 | dots of a line in which no pixel comes out, because of the scroll, the window or an object | [Mode 3 length](https://gbdev.io/pandocs/Rendering.html#mode-3-length) |
| Prefix | the opcode `$CB`, which says that the next byte is an opcode of a second table | [CPU Instruction Set](https://gbdev.io/pandocs/CPU_Instruction_Set.html) |
| PPU | Pixel-Processing Unit, the picture hardware | [Rendering](https://gbdev.io/pandocs/Rendering.html) |
| Pulse channel | a channel whose wave has two levels, high and low; the first two are | [Audio details](https://gbdev.io/pandocs/Audio_details.html#pulse-channels-ch1-ch2) |
| Register, of a mapper | a number that the chip in the cartridge keeps, such as the chosen bank; a game sets it by writing to an address of the ROM | [MBC1](https://gbdev.io/pandocs/MBC1.html#registers) |
| Register pair | two 8-bit registers used as one 16-bit number: BC, DE, HL, and AF on the stack | [CPU registers](https://gbdev.io/pandocs/CPU_Registers_and_Flags.html) |
| Relative jump | `JR`, a jump that says how far to go, up to 128 bytes back or 127 ahead, and not where to | [gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf), 7.7 |
| Rising edge | the moment a signal goes from low to high, or a bit from 0 to 1 | [Interrupt Sources](https://gbdev.io/pandocs/Interrupt_Sources.html#int-48--stat-interrupt) |
| Rotate, shift | the instructions that move every bit of a byte one place to a side; the one that falls out goes to the carry flag, and a rotate brings that bit or the old carry in at the other end, while a shift does not | [RGBDS gbz80(7)](https://rgbds.gbdev.io/docs/gbz80.7) |
| RP | the CGB's register of the infrared port | [CGB Registers](https://gbdev.io/pandocs/CGB_Registers.html#ff56--rp-cgb-mode-only-infrared-communications-port) |
| RTC | real-time clock, `TIMER` in the cartridge type table, in some MBC3 cartridges | [MBC3](https://gbdev.io/pandocs/MBC3.html) |
| SCX, SCY | the background's horizontal and vertical scroll | [Scrolling](https://gbdev.io/pandocs/Scrolling.html) |
| Shade | one of the four greys of the DMG's screen, from white to black; a palette says which one each of a tile's 4 colour numbers gets | [Palettes](https://gbdev.io/pandocs/Palettes.html) |
| Shadow (of the sweep) | the copy of the period that the sweep of the first channel keeps for its sums | [Audio details](https://gbdev.io/pandocs/Audio_details.html#pulse-channel-with-sweep-ch1) |
| SM83 | the CPU core, a relative of the 8080 and the Z80 | [Specifications](https://gbdev.io/pandocs/Specifications.html) |
| SP, stack pointer; stack | the CPU's register with the address of the top of the stack, a pile in memory that grows towards the lower addresses: `PUSH` puts two bytes on it, and `POP` takes them back | [CPU registers](https://gbdev.io/pandocs/CPU_Registers_and_Flags.html) |
| SYS, KEY0 | the CGB's register that chooses its mode, which only the boot ROM can use; KEY0 is an older name | [CGB Registers](https://gbdev.io/pandocs/CGB_Registers.html#ff4c--sys-cgb-mode-only-cpu-mode-select) |
| SPD, KEY1 | the CGB's register of the speed of the CPU; KEY1 is an older name | [CGB Registers](https://gbdev.io/pandocs/CGB_Registers.html#ff4d--spd-cgb-mode-only-prepare-speed-switch) |
| STAT | the LCD status register, and the interrupt it can raise | [STAT](https://gbdev.io/pandocs/STAT.html) |
| STAT blocking | a STAT source that rises while another holds the line high raises no interrupt | [Interrupt Sources](https://gbdev.io/pandocs/Interrupt_Sources.html) |
| STAT line, or wire | the one signal that the four sources of the STAT interrupt share; the interrupt is requested when it goes from low to high | [Interrupt Sources](https://gbdev.io/pandocs/Interrupt_Sources.html#int-48--stat-interrupt) |
| STOP | the instruction that puts the whole console to rest until a button is pressed; on the Color, it also switches the speed | [Using the STOP Instruction](https://gbdev.io/pandocs/Reducing_Power_Consumption.html) |
| Sweep | the slide by itself of the pitch of the first channel | [Audio Registers](https://gbdev.io/pandocs/Audio_Registers.html#ff10--aud1sweep-channel-1-sweep) |
| System counter | a 16-bit number that goes up by one every dot since the console is turned on; the timer, the serial port and the sound take their pace from its bits | [TCAGBD](https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf), 5.1 |
| T-cycle | a tick of the CPU's clock: 4 in a machine cycle, in both speeds | [gb-ctr](https://gekkio.fi/files/gb-docs/gbctr.pdf), 2.2 |
| Tile | an 8 × 8 image of 16 bytes | [Tile Data](https://gbdev.io/pandocs/Tile_Data.html) |
| Tile map | a table of 32 × 32 bytes that says which tile goes in each place of a layer | [Tile Maps](https://gbdev.io/pandocs/Tile_Maps.html) |
| TIMA, TMA, TAC | the timer's counter, the value it reloads and its control | [Timer](https://gbdev.io/pandocs/Timer_and_Divider_Registers.html) |
| Transparent pixel | one of the colour number 0 in an object: what is under it shows | [Palettes](https://gbdev.io/pandocs/Palettes.html) |
| Trigger | the write that starts a note | [Audio details](https://gbdev.io/pandocs/Audio.html#triggering) |
| Undefined opcode | one of the 11 opcodes with no instruction, which lock the CPU up until the console is turned off | [CPU Instruction Set](https://gbdev.io/pandocs/CPU_Instruction_Set.html) |
| VBlank | the 10 lines after the picture; mode 1 | [Rendering](https://gbdev.io/pandocs/Rendering.html#ppu-modes) |
| VBK, WBK | the CGB's registers that choose a bank: of video RAM, and of work RAM. SVBK is an older name of WBK | [CGB Registers](https://gbdev.io/pandocs/CGB_Registers.html) |
| VRAM | video RAM: tiles and tile maps | [Memory Map](https://gbdev.io/pandocs/Memory_Map.html#vram-memory-map) |
| Wave RAM | the 16 bytes, `$FF30-$FF3F`, where a program draws the wave of the third channel: 32 samples of 4 bits | [Audio Registers](https://gbdev.io/pandocs/Audio_Registers.html#ff30ff3f--wave-pattern-ram) |
| Window, of a bank | the fixed range of addresses where the CPU sees whichever bank is chosen | [MBCs](https://gbdev.io/pandocs/MBCs.html) |
| Window, of the picture | the second layer of tiles, drawn over the background from WX, WY on | [Window](https://gbdev.io/pandocs/Window.html) |
| WRAM | work RAM, the console's main memory | [Memory Map](https://gbdev.io/pandocs/Memory_Map.html) |
| WX, WY | where the window starts: the column plus 7, and the line | [Window](https://gbdev.io/pandocs/Window.html) |
| Zombie mode | changing the volume by hand during a note, with a write that was not meant for it | [Audio details](https://gbdev.io/pandocs/Audio_details.html#obscure-behavior) |

### Register names

Pan Docs renamed some registers; other sources and most emulators keep the historical names.

| Pan Docs | Historical | Pan Docs | Historical |
|---|---|---|---|
| `JOYP` | P1 | `SPD` | KEY1 |
| `AUDENA` | NR52 | `SYS` | KEY0 |
| `AUDTERM` | NR51 | `VDMA_SRC_HIGH`, `VDMA_SRC_LOW` | HDMA1, HDMA2 |
| `AUDVOL` | NR50 | `VDMA_DEST_HIGH`, `VDMA_DEST_LOW` | HDMA3, HDMA4 |
| `AUD1SWEEP` to `AUD1HIGH` | NR10 to NR14 | `VDMA_LEN` | HDMA5 |
| `BGPI`, `BGPD` | BCPS, BCPD | `OBPI`, `OBPD` | OCPS, OCPD |
| `WBK` | SVBK | | |

## Emulation terms

| Term | Meaning |
|---|---|
| `Marshal` | the part of Ruby that writes objects as bytes, and makes them again from those |
| A/B comparison | two versions measured alternately in one session, so the machine's drift affects both |
| Catch-up | running a component from where it stopped to the current time, only when someone looks at it |
| Chunk, of sound | the samples that the sound card gets at a time: 804, a little more than a frame has |
| Dead zone | how far a stick can be from the middle and still count as resting |
| Deadline | the time of a component's next event that the CPU must not run past |
| Digest | a fingerprint (SHA-256) of all the pictures of a run, or of all its samples; equal digests mean equal output |
| Dump | a copy of a cartridge's contents in a file |
| Fingerprint | a short number computed from something long, which changes when that thing changes; also called a digest |
| Frontend | what shows the picture and plays the sound; never part of the core |
| Gap, of the sound | a moment when the sound card has no samples to play, which is heard as a crackle; also called an underrun |
| Headless | with no window: the emulator runs, and leaves pictures and digests |
| Held opcode | one that the CPU has read and not run yet, because a copy to video RAM came in between, or because of the defect of `HALT` |
| Hot path | code that runs per instruction, access, dot or sound step, where every call costs |
| Hot-plugging | connecting a device while the program runs |
| Judge | a test ROM or a data set, made by others, that says whether the emulation is right |
| Latch, of a clock | a copy of its registers, which stands still until the game asks for another, so that they can be read one by one ([MBC3](https://gbdev.io/pandocs/MBC3.html#6000-7fff---latch-clock-data-write-only)) |
| Latency | the delay between producing a sound and hearing it |
| Leap | many dots of a line drawn at once, up to the next one in which something may change; the result is that of drawing them one by one |
| Mealybug Tearoom | a suite of free test programs, not a game, that change the picture in the middle of a line; `rake test_roms:fetch` downloads it |
| Pending interrupt | requested by a device and enabled by the program, waiting for its turn |
| PCMEM | in a trace, the four bytes from the program counter on: the instruction about to run, and what follows it |
| PCM12, PCM34 | the CGB's registers that tell the level of each sound channel, two in each |
| PCM | pulse-code modulation: sound kept as its level at each moment, one number after the other |
| PipeWire, PulseAudio | the programs of a Linux desktop that take the sound of every other program to the sound card |
| Pacing | keeping the game at the speed of the console, by waiting after each frame |
| Post-boot state | the registers as the boot ROM leaves them, where this emulator starts when it has none |
| Preview | a game that plays by itself, with no sound, above the list |
| Real time | 59.73 frames per second, the console's own pace |
| RIFF | Resource Interchange File Format: a file made of pieces, each with a name and a size; a WAV file is one |
| Run | a stretch over which a sound channel's output does not change, advanced at once |
| Sample | the level of the sound in a moment, as a number; 48 000 of them a second make what the sound card plays |
| Save, `.sav` | the file with what the battery of a cartridge keeps: its RAM and, in some, its clock |
| Slot | a numbered place for a state |
| State, save state | everything that the console has at one moment, written in a file, so that the game can go back to it |
| Sync point | an access that forces a component to catch up |
| Tag | what the name of a file says in brackets about the version of a game, such as `(USA)` |
| Trace | a log with the state of the CPU before each instruction; comparing it with a right one shows the first instruction that went wrong |
| WAV | Waveform Audio File Format: a sound file with the samples as they are, with no compression |

## Computing terms

| Term | Meaning |
|---|---|
| Ahead of time (AOT) | compiled into a program before it runs, and not while it runs, as a JIT does |
| Allowance | here, how much time the JIT may spend on compiling in each frame, so that no frame pays for all of the work |
| Atomic write | one that happens whole or not at all, whatever interrupts it |
| Baseline | the code as it is, to which a variant is compared |
| Checksum | a number computed from some bytes, which shows whether they changed. The header's is a small sum, which two different headers can share; that of a file is a SHA-256, which in practice no two files share |
| CI | continuous integration: the checks GitHub runs on every push |
| D-Bus | how the programs of a session of a Linux desktop send messages to each other; the bus is what carries them |
| Digest of a package | the checksum of the list of its files' checksums, so one value stands for all of them |
| Fork | a copy of someone's repository in one's own GitHub account |
| GPU | the graphics processor of the computer |
| HTTP, URL | the protocol of the web, and the address of a file on it |
| Interpreter | the part of Ruby that runs a program step by step, without turning it into machine code |
| JIT | just-in-time compiler: turns running code into machine code |
| JSON, YAML | text formats for data |
| KiB, MiB | kibibyte and mebibyte: 1024 bytes, and 1024 times that; `KIBIBYTE` in the code |
| Manifest | the list of the packages to fetch, each with its version and checksum: `spec/fixtures/test_roms.yml` |
| OpenGL | the interface through which programs draw with the graphics card |
| Pending | an RSpec example that is reported but not run, with the reason |
| PNG, ZIP | an image format and an archive format; both compress with zlib |
| Profile | a record of where the processor was, taken thousands of times a second, which says where the time goes; for ZJIT, a look at how a method is used, taken before compiling it |
| raylib | the library, written in C, that opens the window, draws, and reads the keyboard and gamepads |
| RGB555 | a colour of 15 bits, 5 for each of red, green and blue |
| Revision | of the hardware, one of the versions of its chips, such as DMG-CPU C; of the code, in the benchmarks, the version that a commit has |
| Shader | a small program that the graphics card runs for each pixel |
| SHA-256 | the hash used for checksums and digests |
| Socket | a point where two programs connect and talk; on Linux it can have the name of a file |
| Spinel | the ahead-of-time compiler of matz, the author of Ruby: it turns a whole Ruby program into C, and that into an executable ([what it does with this emulator](spinel.md)) |
| Stall | a frame that takes much longer than the others, for instance because the JIT is compiling |
| TDD | test-driven development: the test is written, and seen failing, before the code |
| Type seed | a note, in a file apart from the code, that tells Spinel which kind of value a place always holds, so that the program does not ask each time |
| Variant | the same code written another way, only to compare speeds |
| Warm-up | what runs before a measurement, so that the JIT has compiled and the game is where it is worth measuring |
| Workaround | a way past a defect that is somebody else's, kept only until they correct it. Those for Spinel are in `spinel/workarounds/` ([Spinel](spinel.md#what-stood-in-the-way)) |
| Workload | the piece of work that a benchmark always repeats |
| Worktree | a second copy of a git repository, at another commit |
| YJIT, ZJIT | the two JITs of CRuby; ZJIT, the newer, is this project's target since plan 40 |

## Bit operations

Each entry is the anchor of a `# glossary: <term>` tag on a hot-path line, and names the `Ruby::Gbc::Bits` helper that
code off the hot path calls instead. A tag names the **intent**, not the expression: `low-byte` and `wrap-to-byte` are
both `& BYTE_MASK`. Inside these idioms the byte width `8` and the single bit `1` are not magic numbers. `Bits` gets
each helper with its first use.

### wrap-to-byte

- Inline: `value & BYTE_MASK` (`BYTE_MASK = 0xFF`). Helper: `Bits.wrap_to_byte(value)`.
- An 8-bit register overflowing: `$100` becomes `$00`.

### wrap-to-word

- Inline: `value & WORD_MASK` (`WORD_MASK = 0xFFFF`). Helper: `Bits.wrap_to_word(value)`.
- A 16-bit register pair or address overflowing past `$FFFF`.

### low-byte

- Inline: `word & BYTE_MASK`. Helper: `Bits.low_byte(word)`.
- The low half of a 16-bit value: `$12AB` gives `$AB`.

### high-byte

- Inline: `word >> 8`. Helper: `Bits.high_byte(word)`.
- The high half of a 16-bit value: `$12AB` gives `$12`.

### combine-bytes

- Inline: `(high << 8) | low`. Helper: `Bits.combine_bytes(low:, high:)`.
- A 16-bit value from its halves, as the pairs BC, DE and HL.

### combine-nibbles

- Inline: `(high << NIBBLE_WIDTH) | low`. Helper: `Bits.combine_nibbles(low:, high:)`.
- A byte from its halves, each a number from 0 to 15: `$A` and `$B` give `$AB`.

### high-nibble

- Inline: `byte >> NIBBLE_WIDTH` (`NIBBLE_WIDTH = 4`). Helper: `Bits.high_nibble(byte)`.
- The upper 4 bits as a number from 0 to 15; it picks the row of the opcode table.

### low-nibble

- Inline: `byte & LOW_NIBBLE_MASK` (`LOW_NIBBLE_MASK = 0x0F`). Helper: `Bits.low_nibble(byte)`.
- The lower 4 bits: the units of a number with a decimal digit in each half of the byte.

### low-bits

- Inline: `value & MASK`, the mask a run of ones from bit 0. Helper: `Bits.low_bits(value, MASK)`.
- The bits a narrower register keeps: a 5-bit bank number.

### bit-field

- Inline: `(value >> SHIFT) & MASK`, with no mask when nothing is above the field. Helper:
  `Bits.bit_field(value, position:, width:)`.
- A small number kept in some bits in the middle of a larger one: the colour of one pixel among the 8 of a tile's row.

### lowest-bit

- Inline: `value & -value`. Nothing off the hot paths needs it so far.
- The lowest bit that is on, alone: the pending interrupt that goes first. 0 when every bit is off.

### block-number

- Inline: `address >> WIDTH`, masked when the higher bits do not count. Helper: `Bits.block_number(address, WIDTH)`.
- Which block of memory an address falls in, when the memory is split into equal blocks of 2 to the power of `WIDTH`
  bytes: with blocks of 8 KiB (`WIDTH = 13`), `$A123` is in block 5.

### signed-byte

- Inline: `(byte ^ SIGN_BIT) - SIGN_BIT` (`SIGN_BIT = 0x80`). Helper: `Bits.signed_byte(byte)`.
- A byte read as -128 to 127, as the offset of `JR` and the tile numbers of the signed addressing mode.

### bitwise-logic

- Inline: `left & right`, `left | right` and `left ^ right`. Nothing off the hot paths needs it so far.
- The instructions AND, OR and XOR themselves, which combine two bytes one bit at a time.

### flip-bits

- Inline: `byte ^ BYTE_MASK`. Nothing off the hot paths needs it so far.
- Every 0 becomes 1 and every 1 becomes 0, as `CPL` does: `$35` gives `$CA`.

### move-bits

- Inline: `(byte << 1) & BYTE_MASK` and `byte >> 1`, joined with `|` to the bit that comes in, if any: `| 1` at the
  low end, `| (1 << HIGHEST_BIT_POSITION)` at the high one. Nothing off the hot paths needs it so far.
- Every bit of a byte goes one place to the left or to the right, as in the rotates and shifts: `$81` moved to the right
  gives `$40`.
- A queue of pixels in one Integer moves by the size of a pixel, `(queue << BITS_PER_PIXEL) & QUEUE_MASK`: the first
  one falls out, and the next takes its place.

### outer-bit

- Inline: `byte >> HIGHEST_BIT_POSITION` (`HIGHEST_BIT_POSITION = 7`) and `byte & BIT_0` (`BIT_0 = 0x01`).
  Nothing off the hot paths needs it so far.
- The bit at one end of a byte, as 0 or 1: the one that falls out when the bits move to that side.

### swap-nibbles

- Inline: `((byte << NIBBLE_WIDTH) & BYTE_MASK) | (byte >> NIBBLE_WIDTH)`. Nothing off the hot paths needs it so far.
- The two halves of a byte change places, as `SWAP` does: `$1F` gives `$F1`.

### bits-off, bits-on

- Inline: `byte & ~MASK` and `byte | MASK`. Nothing off the hot paths needs it so far.
- The bits of the mask go off, or on, and the others stay. `~` flips every bit of the mask.

### replace-bits

- Inline: `(value & ~MASK) | part`, with the part already in its place. Helper: `Bits.replace_bits(value, MASK, part)`.
- The bits of the mask become those of the part, and the others stay.

### keep-bits

- Inline: `value & MASK`, with a mask of any shape. Helper: `Bits.keep_bits(value, MASK)`.
- The bits of the mask stay, and the others go off. When the mask starts at bit 0, it is `low-bits`.

### flag-set, flag-clear

- Inline: `(value & FLAG) != 0` and `(value & FLAG) == 0`. Off hot paths: `anybits?` and `nobits?`.
- Whether a flag is on. The operators are inline because the JITs compile them, while the predicates are calls into C
  ([inherited findings](inherited-findings.md)).

### join-flags

- Inline: `(first ? FIRST_FLAG : 0) | (second ? SECOND_FLAG : 0)`. Only hot paths need it so far.
- One byte from several flags, each in a bit of its own, as the register F.

### half-carry

- Inline: `((left ^ right ^ result) & HALF_CARRY_BIT) != 0` (`HALF_CARRY_BIT = 0x10`).
- Whether an 8-bit addition or subtraction carried between bits 3 and 4, the SM83's H flag
  ([CPU registers and flags](https://gbdev.io/pandocs/CPU_Registers_and_Flags.html)).
- In a 16-bit addition the bit is `WORD_HALF_CARRY_BIT`, 0x1000, the same place in the high byte.

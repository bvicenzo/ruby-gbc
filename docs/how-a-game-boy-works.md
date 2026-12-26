# How a Game Boy works, and how we imitate one

A guide for readers who have never written an emulator. It explains the machine, the ideas the plans rely on, and the
choices this project made, in plain words. [`architecture.md`](architecture.md) says the same things precisely, and
[`GLOSSARY.md`](GLOSSARY.md) defines each term. Every hardware fact here comes from the page linked beside it.

## What an emulator is

A game cartridge holds a program written for one specific machine. An emulator is a program that behaves like that
machine: it reads the same instructions, keeps the same memory, and produces the picture and the sound the real one
would. The game cannot tell the difference, as long as we imitate every detail the game relies on.

"Every detail" is the hard part. Games do not only rely on *what* the hardware does, but also on *when*. Many effects
come from changing something while the screen is half drawn. That is why so much of this project is about time.

## The two machines

| | Original Game Boy (`Dmg`) | Game Boy Color (`Cgb`) |
|---|---|---|
| Processor | SM83 at 4.194304 MHz | the same, and it can double its speed |
| Working memory | 8 KiB | 32 KiB |
| Video memory | 8 KiB | 16 KiB |
| Screen | 160 × 144, 4 shades | 160 × 144, 32 768 colours |
| Sound | 4 channels, stereo | 4 channels, stereo |

Source: [Specifications](https://gbdev.io/pandocs/Specifications.html). DMG stands for "Dot Matrix Game" and CGB for
"Color Game Boy": they are the hardware names every reference document uses, so the code uses them too.

The Color is an extension of the original, not a different machine. So one emulator holds both. We build the original
first, complete and playable; the Color then adds what it has on top. When you run a game made for the original, it
plays on the original by default, and an option plays it on the Color, which gives it colours as the real one does.

## The parts

- **CPU.** Reads instructions one after another: "copy this byte", "add these two", "jump there". It knows nothing about
  pictures or sound.
- **Memory and the bus.** Everything the CPU can touch has an address, a number from `$0000` to `$FFFF` (`$` means
  hexadecimal). The bus is the wiring that decides who answers at each address: the cartridge, the memory, or a device
  ([Memory Map](https://gbdev.io/pandocs/Memory_Map.html)).
- **Registers.** Some addresses are not memory but controls. Writing to `$FF42` scrolls the background; reading `$FF00`
  asks which buttons are pressed.
- **PPU**, the picture processor. Draws the screen by itself, line by line, while the CPU does other things.
- **APU**, the sound processor. Runs four sound generators by itself.
- **Timer.** Counts at a chosen speed and taps the CPU on the shoulder when it overflows.
- **Interrupts.** That tap on the shoulder. The CPU stops what it was doing, runs a small routine, and goes back. The
  PPU uses one to say "I finished the picture, now is a good time to change things".
- **Cartridge and its mapper.** The CPU can only see 32 KiB of a cartridge at a time, and most games are larger. A chip
  in the cartridge, the *mapper* (also called MBC), swaps which part is visible.

## Time, the central problem

On the real machine all the parts run at once. A Ruby program does one thing at a time, so we must interleave them.

The Game Boy's own beat is the **dot**, 4 194 304 per second ([Rendering](https://gbdev.io/pandocs/Rendering.html)). One
picture takes 70 224 dots: 154 lines of 456 dots. That gives 59.73 pictures a second, not 60. The CPU touches memory at
most once every 4 dots; those 4 dots are a **machine cycle**.

The simplest emulator advances every part by one beat, 4 million times a second. That is exact and far too slow in Ruby.

**Catch-up** is the trick we use instead:

1. The CPU runs ahead alone. Every time it touches memory, a counter of dots goes up. That counter is "what time it is".
2. The PPU, the APU and the timer stay behind. They remember the time at which they last worked.
3. When the CPU touches something of theirs, they first catch up to the current time, in one go. What the CPU sees is
   then exactly what the real machine would show.
4. Some events cannot wait for the CPU to ask, such as "the picture is finished". Each part says in advance when its
   next event falls, and the CPU never runs past the nearest one. That is the **deadline**.

It is like colleagues who only update their report when someone asks to read it, except for the meetings on the
calendar. Nobody notices the difference, and most of the walking to and fro disappears.

### Why ruby-nes' version of this is not enough

ruby-nes is the emulator of another console, built the same way. There, nearly every instruction touches a device on its
last cycle, so knowing when the *instruction* ends is enough. On the Game Boy, one instruction can read on its second
machine cycle and write on its third, and the test program `mem_timing` checks exactly that. So here the counter goes up
at **each memory access**, not once per instruction.

This is the rule for everything we bring from ruby-nes: what agrees with the Game Boy's documentation is reused, and
what does not is dropped and built from the documentation.

## Drawing

The picture is built from **tiles**, small 8 × 8 images. A background map says which tile goes where; the **window** is
a second map drawn over it, often a status bar; and up to 40 **objects** (most people say sprites) move freely on top,
at most 10 per line ([Specifications](https://gbdev.io/pandocs/Specifications.html)).

For each line the PPU goes through three modes: it looks for the sprites of the line (80 dots), draws (172 to 289 dots),
then rests ([PPU modes](https://gbdev.io/pandocs/Rendering.html#ppu-modes)). The drawing time varies with what is on the
line. That is unusual among consoles and is the hardest part to get right.

We draw 8 pixels at a time when nothing changes in the middle of them, and pixel by pixel when something does. Both ways
must give the same picture; the first is much faster.

### What a finished picture is

The emulator hands over 160 × 144 numbers, each one a colour of 15 bits: 5 of red, 5 of green, 5 of blue. That is how
the Color stores its colours ([Palettes](https://gbdev.io/pandocs/Palettes.html)). The original has only 4 shades, so a
small table turns each shade into one of those colours. Thanks to that, the window that shows the picture does not need
to know which machine produced it.

### What the Color adds to the picture

Beside each tile of the background there is a second byte, its **attributes**: which of 8 palettes it uses, whether it
is mirrored, and whether it stands in front of the objects. The objects have 8 palettes of their own. Each palette has 4
colours, which the game writes in a small memory inside the PPU.

The rest is the same work, with some steps in other moments. A game that changes a register in the middle of a line
would show the difference by a pixel or two, so the picture of the Color has its own timetable
([plan 26](../plans/26-cgb-palettes-and-attributes.md)).

The screen of the Color was no monitor: it had no light of its own, and its colours mixed a little. The window imitates
it, and the option `--no-colour-correction` shows the colours as the game has them.

### A processor with two speeds

The Color can run its processor twice as fast. The picture and the sound keep their pace: a line of the screen takes
the same time, and the processor does twice as much in it. The clock of this emulator counts the dots of the screen, so
at double speed an access to the memory costs 2 of them instead of 4
([SPD](https://gbdev.io/pandocs/CGB_Registers.html)).

A game asks for the change in a register, and makes it with `STOP`, the instruction that puts the original to sleep. The
console then rests for some 16 thousandths of a second, about a frame, or twice as much on the way back to the normal
speed, and wakes up at the other one. What lives by the clock of the processor changes with it: the timer, the link
cable, and the copy of the table of objects.

### Copying pictures fast

A game has to put its tiles in video RAM, and the processor is slow at it: it moves one byte at a time, and can only do
so while the screen is not being drawn. The Color has a circuit that copies by itself, a **DMA**, 16 bytes at a time,
which is one tile ([VDMA](https://gbdev.io/pandocs/VDMA.html)). The processor stops meanwhile.

A game may ask for the whole copy at once, or for one tile at the end of each line, in the short pause before the next
one is drawn. The second way takes longer, but the game goes on in between. Pokémon Crystal writes its text this way:
before this emulator had it, the boxes of the dialogues were empty.

The odd part is what happens when the copy meets something else. The processor has already read its next instruction
when it stops, even if the copy then writes over it. If the processor was asleep, the copy waits for it to wake up. No
manual tells these things: people found them by writing small programs and looking at what a real console did, and
those programs are our judges ([plan 29](../plans/29-vram-dma.md)).

### A clock in the cartridge

Pokémon Crystal knows whether it is night because its cartridge has a clock, and a battery that keeps it going in a
drawer ([MBC3](https://gbdev.io/pandocs/MBC3.html)). The game never reads the clock itself. It asks for a copy, a
**latch**, and reads that calmly: otherwise 10:59 could turn into 11:00 between the hour and the minutes, and the game
would read 10:00.

Here the clock counts the time of the game while it is played, so that playing it twice in the same way gives the same
pictures. When the game closes, the save gets the time on the clock and the date of the computer. When it opens again,
the clock moves by what passed in between.

### Old games in colour

The Color also plays the games of the original, which know only 4 shades. It gives them colours: 4 for the background
and 4 for each of the two palettes of the objects. Its boot ROM has a list of some 90 games of Nintendo, which it knows
by adding up the letters of their titles, and paints each with colours chosen for it: Pokémon Red is reddish. The others
get the same green, blue and red. Who holds some buttons while the logo is on the screen chooses another set
([Compatibility palettes](https://gbdev.io/pandocs/Power_Up_Sequence.html#compatibility-palettes)). Here that is the
option `--palette`.

## Turning it on

A real Game Boy first runs a tiny program of its own, the **boot ROM**: the logo slides down, a sound plays, and the
game starts. That program belongs to Nintendo, so we cannot distribute it.

What matters to a game is the state the boot ROM leaves behind: the value of each CPU and device register. That state is
documented ([Power-Up Sequence](https://gbdev.io/pandocs/Power_Up_Sequence.html)), so we start directly from it. The
game begins at once, without the logo.

The SameBoy project wrote free boot ROMs that do the same as Nintendo's. If you build them and leave them in a folder
([README](../README.md#the-logo)), the console starts by running them. On the Color the boot ROM also chooses the
colours of a game of the original, and holding a direction while the logo is there gives it others, as on the real one.

## Which Game Boy exactly

Nintendo revised the chips over the years, and the revisions differ in tiny ways. We must choose one of each to imitate,
or no test could say who is right. We chose the revisions with the most evidence:

- **DMG-CPU C** for the original: Blargg's test programs were verified on a real one.
- **CPU CGB E** for the Color: the same, and some sound tests of SameSuite only pass on it. Its picture is that of the
  CPU CGB C, because the tests of the picture were made with that one.

Source: the notes in [game-boy-test-roms](https://github.com/c-sp/game-boy-test-roms/tree/master/src/howto). One suite
of test programs, Mealybug Tearoom, only has reference pictures from other revisions. Where they disagree with ours we
write the difference down instead of guessing.

## How we know it is right

We never judge by "the game seems to work". Other people wrote test programs and ran them on real hardware. Each one
exercises a detail and reports pass or fail, or draws a picture that must match the expected one, pixel by pixel. These
are the **judges**. In every plan the judge exists before the code it judges.

For speed work there is a second tool, the **digest**: a fingerprint of every picture and every sound sample of a run.
If an optimisation changes the fingerprint, it changed the behaviour, and it is rejected.

## Why Ruby makes this interesting

A Game Boy executes about a million machine cycles a second, and draws 23 040 pixels 59.73 times a second. Ruby needs
many of its own steps for each. Two things make it possible: a **JIT**, which turns the hottest Ruby code into machine
code while the program runs (YJIT is the one we target), and a design that avoids needless work, such as catch-up and
drawing 8 pixels at a time. [`inherited-findings.md`](inherited-findings.md) lists what ruby-nes already learned about
this.

## Where to go next

1. The [plans](../plans/README.md), in order. Each opens with an "In plain words" section and closes with a manual test
   and its jargon.
2. The [glossary](GLOSSARY.md), whenever a term is unclear.
3. [Pan Docs](https://gbdev.io/pandocs/), the reference for the hardware, when you want the real thing.

<h1 align="center"><img src="docs/logo.svg" alt="ruby-gbc" width="700"></h1>

<p align="center">
  <a href="../../actions/workflows/ci.yml"><img src="../../actions/workflows/ci.yml/badge.svg?branch=master" alt="CI"></a>
  <a href="../../actions/workflows/ci.yml"><img src="../../raw/badges/coverage.svg" alt="Branch coverage"></a>
  <img src="https://img.shields.io/badge/ruby-4.1.0-CC342D?logo=ruby&logoColor=white" alt="Ruby 4.1.0">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0--or--later-blue" alt="License: GPL-3.0-or-later"></a>
</p>

A Game Boy and Game Boy Color emulator written in pure Ruby.

**Status: under construction.** It reads cartridges and tells what is in them, and its CPU passes the community's tests
of instructions and interrupts. It plays games of the original Game Boy in a window, with the keyboard or a gamepad. It
keeps what you save inside a game, and plays the sound. The Game Boy Color is under way: its games play in colour, and
can double the speed of the processor and copy to video RAM fast. They have the sound of the Color's own chip.

It is a study project. It explores how the Game Boy works, and how fast an accurate emulator in modern Ruby can get,
while the code stays readable for people who do not know the hardware. On a laptop with an i7-1185G7 and Ruby 4.1.0, the
games tried so far run at 9.6 to 36 times the speed of the console with ZJIT, 7.5 to 26 times with YJIT, and 1.2 to 4.2
times with no JIT ([benchmarks](docs/benchmarks.md)). It follows [ruby-nes](https://github.com/bvicenzo/ruby-nes), a
NES emulator built the same way.

## Documentation

- [How a Game Boy works, and how we imitate one](docs/how-a-game-boy-works.md): start here if you have never written an
  emulator
- [Plans](plans/README.md): the road map, the milestones and their status
- [Architecture](docs/architecture.md): components, clock model, conventions and decisions
- [Glossary](docs/GLOSSARY.md): every term and acronym
- [Test ROMs](docs/test-roms.md): the programs that judge the emulation, and their results
- [Reference games](docs/reference-games.md): the four games that must run, and what their cartridges hold
- [Benchmarks](docs/benchmarks.md): how fast it is, and what each attempt to make it faster gave
- [Spinel](docs/spinel.md): the emulator compiled ahead of time, and how fast it is
- [Inherited findings](docs/inherited-findings.md): what ruby-nes already proved about fast Ruby

## Playing

```sh
bundle exec exe/ruby-gbc
```

This shows a list of the games in the folder `roms`. The directions go through it, and A or Start chooses. While you
rest on a game, it plays by itself above the list, with no sound: the first time from its beginning, and after that from
the first moment with something to see, which is kept in `~/.local/share/ruby-gbc/previews`. Below it is said whether
the game is for the original console, for the Color or for both. A heart in the row of a game says that you have a save
of it, and a star that you have a state. Escape, or L and R together on a gamepad, opens a menu over a game, to save and
load states, start again, go back to the list or quit; over the list, it has only what makes sense there.

For another folder, name it, as in `ruby-gbc ~/games`, or [in the config file](#the-controls). And to go straight to a
game, name the game:

```sh
bundle exec exe/ruby-gbc roms/game.gb
```

The arrows are the directions, X is A, Z is B, Enter is Start and the Right Shift is Select. P stops the game, M takes
the sound away or gives it back, minus and equal change the volume, F11 fills the monitor, S saves the picture and
Escape opens the menu. The green text has the frames per second, 59.7 when all goes well, and the compiler that makes
Ruby faster; F hides it or shows it. With `--help` instead of a ROM, the program lists them and the options.

A game of the original is in greys, as it was. With `--model cgb` it plays on the Game Boy Color, which gives it the
colours that the real one chooses for its title, and with `--palette left`, or the name of other buttons, those that the
real one gives to who holds these buttons when it is turned on.

The screen of the Game Boy Color was paler than a monitor and mixed the colours, and the games were painted for it. So
the window imitates it. With `--no-colour-correction` the colours are as the game has them, and so they are always in
the pictures that are saved.

On the full monitor the picture is as large as it can be with its shape. For pixels that are all of the same size, and a
larger border, choose `whole` in the settings, under FIT; `stretch` fills everything. While a game runs, the monitor
does not turn off, even if you touch only the gamepad. That works on GNOME, KDE, Hyprland and most of the other desktops
of Linux; elsewhere the monitor may turn off, and nothing else changes.

The letters of the menus are half as large as the pixels of a game, so they look best when SIZE is an even number. At 1
they cannot be read: `ruby-gbc --scale 4` makes the window larger again.

What you save inside a game is kept in `~/.local/share/ruby-gbc/saves`, or in `ruby-gbc/saves` of the folder in
`$XDG_DATA_HOME`, in a file with the name of the ROM and the ending `.sav`. It is written a second or two after the game
saves, and when the window closes; if the game never stops using that memory, every 10 seconds. The file is the memory
of the cartridge and, for games with a clock, the time after it, in the form that most emulators share, so theirs work
here, and ours there. The clock goes on while the game is closed, and while the window is paused, as the battery of a
real cartridge keeps it going. Two ROMs whose names differ only in the folder or the ending share a save.

You can also keep the whole game as it is at any moment, even where the game does not let you save, and go back to it:
F5 keeps it, and F7 goes back. There are 10 slots for each game, and F6 and F8 choose one. The menu does the same, and
shows the picture of each slot. They are in `~/.local/share/ruby-gbc/states`. After you go back, the save of the game is
that of then too. A new version of ruby-gbc may refuse the states of an older one, so do not leave in them what you do
not want to lose: save in the game.

### The controls

A USB or Bluetooth gamepad plays too, together with the keyboard, and so does a second one, for the same player. They
can be connected and pulled out while a game runs.
The buttons go by their letters, as on a gamepad of Nintendo: A is the one on the right, and B the lowest. The other two
repeat them, and the left stick is the directions.

The menu has two screens to change what follows with no text file. SETTINGS has the volume, the size of the window, the
full screen, the colours, and the console and the palette of the next game that you choose. CONTROLS has the key and the
button of each action: A waits for a new one, Select brings back the one that it had at first, and left and right go
from the keyboard to the gamepad. What you change there is kept in the config file when the menu closes. The options of
the command line win over the file, for that run only.

The file `~/.config/ruby-gbc/config.yml`, or `ruby-gbc/config.yml` of the folder in `$XDG_CONFIG_HOME`, or the one that
`--config` names, changes the keys and the buttons, and has the settings:

```yaml
keys:
  a: space                  # one key
  b: [z, left_control]      # or more
  mute: []                  # or none
gamepad:
  save_state: left_trigger_1
  load_state: right_trigger_1
roms_directory: ~/games     # the games of the list
volume: 70                  # from 0 to 100, in tens
scale: 4                    # how many times larger the picture is
full_screen: yes            # fill the monitor
fit: whole                  # or largest, or stretch
colour_correction: no       # the colours as the game has them
model: cgb                  # or dmg, the original
palette: up+a               # for the games of the original on the Color
```

`keys` and `gamepad` take `a`, `b`, `select`, `start`, `up`, `down`, `left`, `right`, `pause`, `screenshot`,
`frame_rate`, `mute`, `volume_down`, `volume_up`, `full_screen`, `save_state`, `load_state`, `previous_slot`,
`next_slot`, `menu` and `quit`, which has none until you choose one, and goes from a game to the list, or ends the
program where there is no list. What you do not name stays as it was, but a key that you give to one action leaves the
one that had it: with `a: z`, B needs another. If something is wrong, the program says the line and does not start. L
and R alone act when you let them go, so that both together only open the menu.

When you change something in the menu, the program writes the whole file again, and comments in it are lost. A file
that you wrote is kept beside the new one, as `config.yml.bak`.

The names are those of
[raylib](https://github.com/raysan5/raylib/blob/e9ada7551588220bfa2ad18e85a48e162b897138/src/raylib.h), in small
letters: of its `KEY_SPACE` write `space`, and of `GAMEPAD_BUTTON_LEFT_TRIGGER_1`, `left_trigger_1`. They stand for
places: `z` is the key at the bottom left of an American keyboard, and `right_face_down` the lowest of the four buttons
on the right. The stick has `left_stick_up`, `left_stick_down`, `left_stick_left` and `left_stick_right`, and
`both_triggers_1` is L and R together.

If a gamepad does nothing, or its buttons are mixed up, raylib does not know it well. Look for its line in
[SDL_GameControllerDB](https://github.com/mdqinc/SDL_GameControllerDB), the one that ends with your system, such as
`platform:Linux,`, and give it like this:

```yaml
gamepad_mappings: |
  03000000790000001100000010010000,Retrolink SNES Controller,a:b2,b:b1,back:b8,platform:Linux,
```

The program checks only the form of the line, and not whether it is right, so try the buttons after that.

### The logo

A real Game Boy shows a logo before the game. The program that does it, the boot ROM, is Nintendo's and is not here, but
the [SameBoy](https://github.com/LIJI32/SameBoy) project wrote free ones, which draw the logo that is in the cartridge
and, on the Color, SameBoy's own above it. To build them you need `git`, `make`, a C compiler and
[RGBDS](https://rgbds.gbdev.io/install), the tools that turn the language of the Game Boy into a program for it:

```sh
git clone --depth 1 --branch v1.0.5 https://github.com/LIJI32/SameBoy
make -C SameBoy bootroms
mkdir -p ~/.local/share/ruby-gbc/boot-roms
cp SameBoy/build/bin/BootROMs/{dmg,cgb}_boot.bin ~/.local/share/ruby-gbc/boot-roms/
```

From then on every game in a window starts with the logo. With `--no-boot-rom` it starts at once, and `--boot-rom FILE`
runs another. If you set `$XDG_DATA_HOME`, the folder is `ruby-gbc/boot-roms` inside it.

On the Color, hold a direction while the logo is there to give other colours to a game of the original. Do it only with
those: with a game made for the Color, SameBoy's boot ROM makes the console behave like the original, and most of these
games then only say that they need a Color.

### The compilers of Ruby

YJIT and ZJIT are the two compilers of Ruby that make the program faster while it runs. The game plays with ZJIT, the
newer: since Ruby 4.1 it is the faster, and it leaves no more holes in the sound
([how that was done](docs/benchmarks.md#zjit-without-holes-in-the-sound)). A Ruby that was built without it plays
with YJIT. To choose one, or none:

```sh
bundle exec exe/ruby-gbc roms/game.gb --jit yjit
```

The window uses [raylib](https://www.raylib.com), which comes with `bundle install`. On Linux it needs OpenGL; if the
program says that the library cannot be opened, install the package that has `libOpenGL.so.0` (`libopengl0` on Debian
and Ubuntu, `libglvnd` on Arch). It draws through X11, so a Wayland desktop needs XWayland, which most of them bring.

The game follows the pace of the sound card. On Linux it asks PipeWire or PulseAudio to be only 4 thousandths of a
second late, unless the variable `PULSE_LATENCY_MSEC` has another number; with 17 or more the game is slow and the sound
has holes. When the computer is late the sound crackles,
and F tells how many gaps it had. With no sound card the game plays all the same, in silence.

## Development

The project needs Ruby 4.1. The exact version is in `mise.toml`; with [mise](https://mise.jdx.dev/) installed:

```sh
mise install
bundle install
bundle exec rake test_roms:fetch   # test ROMs, CPU cases and logs: 170 MB to download, 480 MB on disk
bundle exec rake                   # tests and lint
```

The specs of the window open hidden windows, and need a display: `WINDOW=1 bundle exec rspec --tag window`.

To play 300 frames of a ROM with no window, and save the last picture:

```sh
bundle exec exe/ruby-gbc run roms/game.gb --frames 300 --screenshot tmp/picture.png
```

It prints two digests, the fingerprints of all the pictures and of all the sound: the same ROM and the same buttons
always give the same ones. The buttons come from a file, with `--input`, and no save is read or written unless `--save`
names one. `--wav tmp/sound.wav` saves the sound. `bundle exec exe/ruby-gbc run --help` explains the options.

To see what a ROM says about itself (title, mapper, sizes, Color support):

```sh
bundle exec rake rom:header ROM='roms/game.gb'
```

To see what the CPU does with it, one instruction to a line:

```sh
bundle exec rake cpu:trace ROM='roms/game.gb' COUNT=10
```

To compare the screen of a test ROM with the picture that its suite expects:

```sh
bundle exec rake test_roms:compare ROM='blargg/halt_bug.gb'
```

To measure the CPU, with the picture that it makes the PPU draw (about a minute):

```sh
bundle exec rake bench:cpu
```

To measure whole games, those of `roms/` that the [benchmark](docs/benchmarks.md) knows and a free ROM (about 6 minutes;
`WORKLOADS=fairylake` and `CONFIGURATIONS=yjit` choose), and to see where their time goes:

```sh
bundle exec rake bench:frames
bundle exec rake profile:frames
```

## Legal

ROMs and Nintendo's boot ROMs are copyrighted, and none is distributed here. Use dumps of cartridges you own. Game Boy
and Game Boy Color are trademarks of Nintendo; this project is not affiliated with Nintendo.

## Licence

[GPL-3.0-or-later](LICENSE).

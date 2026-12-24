# ruby-gbc

A Game Boy and Game Boy Color emulator written in pure Ruby.

**Status: under construction.** It reads cartridges and tells what is in them, and its CPU passes the
community's tests of instructions and interrupts. It draws the whole picture: the background, the
window and the moving objects. It reads the buttons too, but there is no window to play in
and no sound yet: for now it plays a ROM and saves the last picture.

It is a study project. It explores how the Game Boy works, and how fast an accurate emulator in modern Ruby can get,
while the code stays readable for people who do not know the hardware. It follows
[ruby-nes](https://github.com/bvicenzo/ruby-nes), a NES emulator built the same way.

## Documentation

- [How a Game Boy works, and how we imitate one](docs/how-a-game-boy-works.md): start here if you have never written an
  emulator
- [Plans](plans/README.md): the road map, the milestones and their status
- [Architecture](docs/architecture.md): components, clock model, conventions and decisions
- [Glossary](docs/GLOSSARY.md): every term and acronym
- [Test ROMs](docs/test-roms.md): the programs that judge the emulation, and their results
- [Reference games](docs/reference-games.md): the four games that must run, and what their cartridges hold
- [Benchmarks](docs/benchmarks.md): how fast it is, and what each attempt to make it faster gave
- [Inherited findings](docs/inherited-findings.md): what ruby-nes already proved about fast Ruby

## Development

The Ruby version is in `mise.toml`; with [mise](https://mise.jdx.dev/) installed:

```sh
mise install
bundle install
bundle exec rake test_roms:fetch   # test ROMs, CPU cases and logs: 170 MB to download, 480 MB on disk
bundle exec rake                   # tests and lint
```

To play 300 frames of a ROM with no window, and save the last picture:

```sh
bundle exec exe/ruby-gbc run roms/game.gb --frames 300 --screenshot tmp/picture.png
```

It prints a digest, a fingerprint of all the pictures: the same ROM and the same buttons always give the same one. The
buttons come from a file, with `--input`; `bundle exec exe/ruby-gbc run --help` explains the options.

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

## Legal

ROMs and Nintendo's boot ROMs are copyrighted, and none is distributed here. Use dumps of cartridges you own. Game Boy
and Game Boy Color are trademarks of Nintendo; this project is not affiliated with Nintendo.

## Licence

[GPL-3.0-or-later](LICENSE).

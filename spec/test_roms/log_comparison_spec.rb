# frozen_string_literal: true

require 'fileutils'
require 'tmpdir'
require_relative '../support/test_roms/tiny_archive'

RSpec.describe TestRoms::LogComparison do
  describe '.of' do
    context 'when there is no log with the number' do
      let(:directory) { Dir.mktmpdir }

      before { FileUtils.mkdir_p(File.join(directory, 'blargg/cpu_instrs/individual')) }

      after { FileUtils.remove_entry(directory) }

      it 'says which ones there are' do
        expect { described_class.of(12, directory:) }
          .to raise_error(ArgumentError, 'there is no log 12: they go from 1 to 11')
      end
    end

    context 'when there is a log with the number' do
      let(:directory) { Dir.mktmpdir }
      let(:log) { "A:01 F:B0 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFE PC:0100 PCMEM:C3,50,01,00\n" }

      before do
        FileUtils.mkdir_p(File.join(directory, 'blargg/cpu_instrs/individual'))
        FileUtils.mkdir_p(File.join(directory, 'gameboy-doctor'))
        rom = RomImage.with_program([[0x3C]], length: 3)
        File.binwrite(File.join(directory, 'blargg/cpu_instrs/individual/06-ld r,r.gb'), rom)
        File.binwrite(File.join(directory, 'gameboy-doctor/6.zip'), TestRoms::TinyArchive.build('6.log' => log))
      end

      after { FileUtils.remove_entry(directory) }

      it 'compares it with the ROM of the same number' do
        expect(described_class.of(6, directory:).result).to have_attributes(match?: true, lines: 1)
      end
    end

    # The whole log: `bundle exec rake 'cpu:doctor[1]'`.
    context(
      'when it is the log 1',
      :slow,
      test_rom: ['blargg/cpu_instrs/individual/01-special.gb', 'gameboy-doctor/1.zip']
    ) do
      it 'agrees with its first 100 000 lines' do
        expect(described_class.of(1).result(limit: 100_000)).to be_match
      end
    end

    # The ROM needs the timer after this line. The first interrupt is at line 151 347, and the first read of IF that
    # matters ten lines later.
    context(
      'when it is the log 2',
      :slow,
      test_rom: ['blargg/cpu_instrs/individual/02-interrupts.gb', 'gameboy-doctor/2.zip']
    ) do
      it 'agrees with its first 152 007 lines' do
        expect(described_class.of(2).result(limit: 152_007)).to be_match
      end
    end

    # The whole log: `bundle exec rake 'cpu:doctor[3]'`.
    context(
      'when it is the log 3',
      :slow,
      test_rom: ['blargg/cpu_instrs/individual/03-op sp,hl.gb', 'gameboy-doctor/3.zip']
    ) do
      it 'agrees with its first 100 000 lines' do
        expect(described_class.of(3).result(limit: 100_000)).to be_match
      end
    end

    # The whole log: `bundle exec rake 'cpu:doctor[4]'`.
    context(
      'when it is the log 4',
      :slow,
      test_rom: ['blargg/cpu_instrs/individual/04-op r,imm.gb', 'gameboy-doctor/4.zip']
    ) do
      it 'agrees with its first 100 000 lines' do
        expect(described_class.of(4).result(limit: 100_000)).to be_match
      end
    end

    # The whole log: `bundle exec rake 'cpu:doctor[5]'`.
    context(
      'when it is the log 5',
      :slow,
      test_rom: ['blargg/cpu_instrs/individual/05-op rp.gb', 'gameboy-doctor/5.zip']
    ) do
      it 'agrees with its first 100 000 lines' do
        expect(described_class.of(5).result(limit: 100_000)).to be_match
      end
    end

    # The whole log: `bundle exec rake 'cpu:doctor[6]'`.
    context(
      'when it is the log 6',
      :slow,
      test_rom: ['blargg/cpu_instrs/individual/06-ld r,r.gb', 'gameboy-doctor/6.zip']
    ) do
      it 'agrees with its first 100 000 lines' do
        expect(described_class.of(6).result(limit: 100_000)).to be_match
      end
    end

    # The whole log: `bundle exec rake 'cpu:doctor[7]'`.
    context(
      'when it is the log 7',
      :slow,
      test_rom: ['blargg/cpu_instrs/individual/07-jr,jp,call,ret,rst.gb', 'gameboy-doctor/7.zip']
    ) do
      it 'agrees with its first 100 000 lines' do
        expect(described_class.of(7).result(limit: 100_000)).to be_match
      end
    end

    # The whole log: `bundle exec rake 'cpu:doctor[8]'`.
    context(
      'when it is the log 8',
      :slow,
      test_rom: ['blargg/cpu_instrs/individual/08-misc instrs.gb', 'gameboy-doctor/8.zip']
    ) do
      it 'agrees with its first 100 000 lines' do
        expect(described_class.of(8).result(limit: 100_000)).to be_match
      end
    end

    # The whole log: `bundle exec rake 'cpu:doctor[9]'`.
    context(
      'when it is the log 9',
      :slow,
      test_rom: ['blargg/cpu_instrs/individual/09-op r,r.gb', 'gameboy-doctor/9.zip']
    ) do
      it 'agrees with its first 100 000 lines' do
        expect(described_class.of(9).result(limit: 100_000)).to be_match
      end
    end

    # The whole log: `bundle exec rake 'cpu:doctor[10]'`.
    context(
      'when it is the log 10',
      :slow,
      test_rom: ['blargg/cpu_instrs/individual/10-bit ops.gb', 'gameboy-doctor/10.zip']
    ) do
      it 'agrees with its first 100 000 lines' do
        expect(described_class.of(10).result(limit: 100_000)).to be_match
      end
    end

    # The whole log: `bundle exec rake 'cpu:doctor[11]'`.
    context(
      'when it is the log 11',
      :slow,
      test_rom: ['blargg/cpu_instrs/individual/11-op a,(hl).gb', 'gameboy-doctor/11.zip']
    ) do
      it 'agrees with its first 100 000 lines' do
        expect(described_class.of(11).result(limit: 100_000)).to be_match
      end
    end
  end

  describe '#result' do
    subject(:comparison) { described_class.new(rom_path:, log: log.each) }

    let(:directory) { Dir.mktmpdir }
    let(:rom_path) { File.join(directory, 'game.gb') }

    after { FileUtils.remove_entry(directory) }

    context 'when a line differs' do
      # INC A, three times.
      before { File.binwrite(rom_path, RomImage.with_program([[0x3C]], length: 3)) }

      let(:log) do
        [
          'A:01 F:B0 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFE PC:0100 PCMEM:C3,50,01,00',
          'A:02 F:B0 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFE PC:0150 PCMEM:3C,3C,3C,00'
        ]
      end

      it 'stops there, with both lines' do
        expect(comparison.result).to have_attributes(
          lines: 1,
          expected: log.last,
          actual: 'A:01 F:B0 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFE PC:0150 PCMEM:3C,3C,3C,00'
        )
      end
    end

    context 'when every line agrees' do
      before { File.binwrite(rom_path, RomImage.with_program([[0x3C]], length: 3)) }

      let(:log) do
        [
          'A:01 F:B0 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFE PC:0100 PCMEM:C3,50,01,00',
          'A:01 F:B0 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFE PC:0150 PCMEM:3C,3C,3C,00',
          'A:02 F:10 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFE PC:0151 PCMEM:3C,3C,00,00'
        ]
      end

      it 'counts them' do
        expect(comparison.result).to have_attributes(match?: true, lines: 3)
      end
    end

    # LD A, $81; LDH ($02), A; LD A, $08; LDH ($FF), A; LDH A, ($0F); LDH A, ($44); EI; HALT; NOP. The serial transfer
    # wakes the CPU up, and its handler, at $0058, starts with NOP.
    context 'when the ROM reads IF and LY, rests, and is interrupted' do
      before do
        ask_for_the_interrupt = [[0x3E, 0x81], [0xE0, 0x02], [0x3E, 0x08], [0xE0, 0xFF]]
        read_registers_and_rest = [[0xF0, 0x0F], [0xF0, 0x44], [0xFB], [0x76], [0x00]]
        program = ask_for_the_interrupt + read_registers_and_rest
        File.binwrite(rom_path, RomImage.with_program(program, length: 9))
      end

      let(:log) do
        [
          'A:01 F:B0 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFE PC:0100 PCMEM:C3,50,01,00',
          'A:01 F:B0 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFE PC:0150 PCMEM:3E,81,E0,02',
          'A:81 F:B0 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFE PC:0152 PCMEM:E0,02,3E,08',
          'A:81 F:B0 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFE PC:0154 PCMEM:3E,08,E0,FF',
          'A:08 F:B0 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFE PC:0156 PCMEM:E0,FF,F0,0F',
          'A:08 F:B0 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFE PC:0158 PCMEM:F0,0F,F0,44',
          'A:01 F:B0 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFE PC:015A PCMEM:F0,44,FB,76',
          'A:90 F:B0 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFE PC:015C PCMEM:FB,76,00,00',
          'A:90 F:B0 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFE PC:015D PCMEM:76,00,00,00',
          'A:90 F:B0 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFC PC:0059 PCMEM:00,00,00,00'
        ]
      end

      it 'reads them as the logs do, with no line for the rest nor for the first instruction of the handler' do
        expect(comparison.result).to have_attributes(match?: true, lines: 10)
      end
    end

    # HALT, with the interrupts disabled in IE.
    context 'when the CPU rests, and nothing wakes it up' do
      before { File.binwrite(rom_path, RomImage.with_program([[0x76]], length: 1)) }

      let(:log) do
        [
          'A:01 F:B0 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFE PC:0100 PCMEM:C3,50,01,00',
          'A:01 F:B0 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFE PC:0150 PCMEM:76,00,00,00',
          'A:01 F:B0 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFE PC:0151 PCMEM:00,00,00,00'
        ]
      end

      it 'stops there, and says so' do
        expect(comparison.result)
          .to have_attributes(lines: 2, expected: log.last, actual: 'the CPU rests, and nothing wakes it up')
      end
    end

    context 'when there is a limit' do
      before { File.binwrite(rom_path, RomImage.with_program([[0x3C]], length: 3)) }

      let(:log) do
        [
          'A:01 F:B0 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFE PC:0100 PCMEM:C3,50,01,00',
          'a line that differs'
        ]
      end

      it('looks at no more lines') { expect(comparison.result(limit: 1)).to have_attributes(match?: true, lines: 1) }
    end
  end
end

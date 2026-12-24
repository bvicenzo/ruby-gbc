# frozen_string_literal: true

require_relative '../../rakelib/cpu_trace_report'

RSpec.describe CpuTraceReport do
  describe '#print' do
    subject(:report) { described_class.new(cartridge:, count:) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(image) }

    context 'when HALT runs before the count, and nothing wakes the CPU up' do
      let(:count) { 5 }
      let(:image) { RomImage.build(replaced_bytes: { 0x0101 => 0x76 }) }

      it 'prints a line for each instruction that ran, and says why there are no more' do
        print_two_lines = output(/\A.* PC:0100 .*\n.* PC:0101 PCMEM:76,.*\n\z/).to_stdout
        say_why = output("No more lines: HALT put the CPU to rest, and nothing woke it up in a second.\n").to_stderr

        expect { report.print }.to print_two_lines.and say_why
      end
    end

    context 'when STOP runs before the count' do
      let(:count) { 5 }
      let(:image) { RomImage.build(replaced_bytes: { 0x0101 => 0x10 }) }

      it 'prints a line for each instruction that ran, and says why there are no more' do
        print_two_lines = output(/\A.* PC:0100 .*\n.* PC:0101 PCMEM:10,.*\n\z/).to_stdout
        say_why = output("No more lines: STOP put the console to rest.\n").to_stderr

        expect { report.print }.to print_two_lines.and say_why
      end
    end

    context 'when an undefined opcode runs before the count' do
      let(:count) { 5 }
      let(:image) { RomImage.build(replaced_bytes: { 0x0101 => 0xD3 }) }

      it 'prints a line for each instruction that ran, and says why there are no more' do
        print_two_lines = output(/\A.* PC:0100 .*\n.* PC:0101 PCMEM:D3,.*\n\z/).to_stdout
        say_why = output("No more lines: the undefined opcode $D3 locked the CPU up.\n").to_stderr

        expect { report.print }.to print_two_lines.and say_why
      end
    end

    # LD A, 1; LDH ($FF), A; EI; NOP; INC B. The VBlank requested since the boot is taken instead of INC B.
    context 'when an interrupt takes the place of an instruction' do
      let(:count) { 6 }

      let(:image) { RomImage.with_program([[0x3E, 0x01], [0xE0, 0xFF], [0xFB], [0x00], [0x04]], length: 5) }

      it 'goes on in the handler, with no line for the instruction that did not run' do
        expect { report.print }.to output(/ PC:0154 .*\n.* PC:0155 .*\n.* PC:0040 .*\n\z/).to_stdout
      end
    end

    # LD A, 8; LDH ($FF), A; LD A, $81; LDH ($02), A; HALT; INC B. The end of the serial transfer wakes the CPU up.
    context 'when an interrupt wakes the CPU up' do
      let(:count) { 7 }

      let(:image) do
        RomImage.with_program([[0x3E, 0x08], [0xE0, 0xFF], [0x3E, 0x81], [0xE0, 0x02], [0x76], [0x04]], length: 6)
      end

      it 'goes on with the instruction after HALT' do
        expect { report.print }.to output(/ PC:0158 PCMEM:76,.*\n.* PC:0159 PCMEM:04,.*\n\z/).to_stdout
      end
    end

    context 'when the CPU runs as many instructions as the count' do
      let(:count) { 5 }
      let(:image) { RomImage.build(replaced_bytes: { 0x0100 => 0x18, 0x0101 => 0xFE }) }

      it('prints that many lines') { expect { report.print }.to output(/\A(A:.* PC:0100 .*\n){5}\z/).to_stdout }
    end
  end
end

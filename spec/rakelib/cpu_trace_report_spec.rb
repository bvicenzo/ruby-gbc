# frozen_string_literal: true

require_relative '../../rakelib/cpu_trace_report'

RSpec.describe CpuTraceReport do
  describe '#print' do
    subject(:report) { described_class.new(cartridge:, count: 5) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(image) }

    context 'when HALT runs before the count' do
      let(:image) { RomImage.build(replaced_bytes: { 0x0101 => 0x76 }) }

      it 'prints a line for each instruction that ran, and says why there are no more' do
        print_two_lines = output(/\A.* PC:0100 .*\n.* PC:0101 PCMEM:76,.*\n\z/).to_stdout
        say_why = output("No more lines: HALT put the CPU to rest.\n").to_stderr

        expect { report.print }.to print_two_lines.and say_why
      end
    end

    context 'when STOP runs before the count' do
      let(:image) { RomImage.build(replaced_bytes: { 0x0101 => 0x10 }) }

      it 'prints a line for each instruction that ran, and says why there are no more' do
        print_two_lines = output(/\A.* PC:0100 .*\n.* PC:0101 PCMEM:10,.*\n\z/).to_stdout
        say_why = output("No more lines: STOP put the console to rest.\n").to_stderr

        expect { report.print }.to print_two_lines.and say_why
      end
    end

    context 'when an undefined opcode runs before the count' do
      let(:image) { RomImage.build(replaced_bytes: { 0x0101 => 0xD3 }) }

      it 'prints a line for each instruction that ran, and says why there are no more' do
        print_two_lines = output(/\A.* PC:0100 .*\n.* PC:0101 PCMEM:D3,.*\n\z/).to_stdout
        say_why = output("No more lines: the undefined opcode $D3 locked the CPU up.\n").to_stderr

        expect { report.print }.to print_two_lines.and say_why
      end
    end

    context 'when the CPU runs as many instructions as the count' do
      let(:image) { RomImage.build(replaced_bytes: { 0x0100 => 0x18, 0x0101 => 0xFE }) }

      it('prints that many lines') { expect { report.print }.to output(/\A(A:.* PC:0100 .*\n){5}\z/).to_stdout }
    end
  end
end

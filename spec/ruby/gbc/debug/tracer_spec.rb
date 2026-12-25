# frozen_string_literal: true

# The format: https://github.com/robert/gameboy-doctor, § Log the state of your CPU.
RSpec.describe Ruby::Gbc::Debug::Tracer do
  describe '#line' do
    subject(:tracer) { described_class.new(cpu:, bus:) }

    let(:cpu) { Ruby::Gbc::Cpu.new(bus:, registers:).tap { |new_cpu| new_cpu.video_dma = video_dma } }
    let(:video_dma) { instance_double(Ruby::Gbc::Cgb::VideoDma, run: nil) }

    context 'when the instruction is in the middle of the memory' do
      let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(image) }
      let(:image) { RomImage.with_program([[0x00], [0xC3, 0xAB, 0x02], [0xFF]], length: 3) }
      let(:registers) do
        Ruby::Gbc::Cpu::Registers.new(
          accumulator: 0x01,
          flags: 0xB0,
          register_b: 0x02,
          register_c: 0x13,
          register_d: 0x04,
          register_e: 0xD8,
          register_h: 0x05,
          register_l: 0x4D,
          stack_pointer: 0x0FFE,
          program_counter: 0x0150
        )
      end

      it 'has the registers, and the four bytes from the program counter on' do
        expect(tracer.line)
          .to eq('A:01 F:B0 B:02 C:13 D:04 E:D8 H:05 L:4D SP:0FFE PC:0150 PCMEM:00,C3,AB,02')
      end

      it('lets no time pass') { expect { tracer.line }.not_to change(bus, :elapsed_dots) }
    end

    # The CPU of the Color reads the next opcode before a copy to video RAM, and runs it after.
    context 'when the CPU has read the opcode already' do
      let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(image) }
      let(:image) { RomImage.with_program([[0x3E, 0x42], [0x06, 0x07]]) }
      let(:registers) { Ruby::Gbc::Cpu::Registers.new(program_counter: 0x0150) }

      before { cpu.make_way_for_copy }

      it('has the address where it is') { expect(tracer.line).to end_with('PC:0150 PCMEM:3E,42,06,07') }
    end

    context 'when the instruction is at the last address' do
      let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(image) }
      let(:image) { RomImage.build(replaced_bytes: { 0x0000 => 0x12, 0x0001 => 0x34, 0x0002 => 0x56 }) }
      let(:registers) { Ruby::Gbc::Cpu::Registers.new(program_counter: 0xFFFF) }

      it('goes on from $0000') { expect(tracer.line).to end_with('PC:FFFF PCMEM:FF,12,34,56') }
    end
  end
end

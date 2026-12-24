# frozen_string_literal: true

# https://gbdev.io/pandocs/Accessing_VRAM_and_OAM.html: while the PPU reads OAM, the CPU's writes are ignored, and its
# reads give $FF. That goes for the area after OAM too, which on the first model reads $00 at other times:
# https://gbdev.io/pandocs/Memory_Map.html#fea0feff-range
RSpec.describe Ruby::Gbc::Ppu::ObjectMemory do
  describe '#read' do
    subject(:object_memory) { described_class.new(clock:, timing: Ruby::Gbc::Ppu::FrameTiming.new(position: 0)) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 300) }

    before do
      object_memory.write(0xFE9F, 0x12)
      object_memory.write(0xFEA0, 0x34)
    end

    context 'when the PPU uses it' do
      it 'gives $FF, also in the area after it', :aggregate_failures do
        allow(clock).to receive(:elapsed_dots).and_return(100)

        expect(object_memory.read(0xFE9F)).to eq(0xFF)
        expect(object_memory.read(0xFEA0)).to eq(0xFF)
      end
    end

    context 'when the PPU does not use it' do
      it('gives what was written') { expect(object_memory.read(0xFE9F)).to eq(0x12) }

      it 'gives $00 in the area after it, which keeps nothing', :aggregate_failures do
        expect(object_memory.read(0xFEA0)).to eq(0x00)
        expect(object_memory.read(0xFEFF)).to eq(0x00)
      end
    end
  end

  describe '#write' do
    subject(:object_memory) { described_class.new(clock:, timing: Ruby::Gbc::Ppu::FrameTiming.new(position: 0)) }

    let(:clock) { instance_double(Ruby::Gbc::Bus) }

    context 'when the PPU uses it' do
      before { allow(clock).to receive(:elapsed_dots).and_return(100, 300) }

      it 'changes nothing' do
        object_memory.write(0xFE00, 0x12)

        expect(object_memory.read(0xFE00)).to eq(0x00)
      end
    end

    # The last machine cycle before mode 3, in which only writes get through.
    context 'when the PPU has already stopped the reads, and not the writes' do
      before { allow(clock).to receive(:elapsed_dots).and_return(456 + 80) }

      it 'changes the memory' do
        object_memory.write(0xFE00, 0x12)
        allow(clock).to receive(:elapsed_dots).and_return(456 + 300)

        expect(object_memory.read(0xFE00)).to eq(0x12)
      end
    end
  end
end

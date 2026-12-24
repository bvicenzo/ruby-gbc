# frozen_string_literal: true

# https://gbdev.io/pandocs/Accessing_VRAM_and_OAM.html: while the PPU reads VRAM, the CPU's writes are ignored, and its
# reads give $FF.
RSpec.describe Ruby::Gbc::Ppu::VideoMemory do
  # What the boot ROM left. The renderer keeps the list of bytes, so it has to stay the same.
  describe '#load' do
    subject(:video_memory) { described_class.new(bytes:, clock:, timing:, renderer:) }

    let(:bytes) { Array.new(0x2000, 9) }
    let(:timing) { Ruby::Gbc::Ppu::FrameTiming.new(position: 0, renderer: FixedLineEnds.new) }
    let(:renderer) { instance_double(Ruby::Gbc::Ppu::Renderer) }
    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 100) }

    it 'puts the bytes from the start on, even while the PPU draws' do
      video_memory.load([1, 2, 3])

      expect(bytes.first(4)).to eq([1, 2, 3, 9])
    end
  end

  describe '#read' do
    subject(:video_memory) { described_class.new(bytes:, clock:, timing:, renderer:) }

    let(:bytes) { Array.new(0x2000, 0) }
    let(:timing) { Ruby::Gbc::Ppu::FrameTiming.new(position: 0, renderer: FixedLineEnds.new) }
    let(:renderer) { instance_double(Ruby::Gbc::Ppu::Renderer, catch_up: nil) }
    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }

    before { video_memory.write(0x9FFF, 0x12) }

    context 'when the PPU draws' do
      it 'gives $FF' do
        allow(clock).to receive(:elapsed_dots).and_return(100)

        expect(video_memory.read(0x9FFF)).to eq(0xFF)
      end
    end

    context 'when the PPU does not draw' do
      it 'gives what was written', :aggregate_failures do
        expect(video_memory.read(0x9FFF)).to eq(0x12)
        expect(video_memory.read(0x8000)).to eq(0x00)
      end
    end
  end

  describe '#write' do
    subject(:video_memory) { described_class.new(bytes:, clock:, timing:, renderer:) }

    let(:bytes) { Array.new(0x2000, 0) }
    let(:timing) { Ruby::Gbc::Ppu::FrameTiming.new(position: 0, renderer: FixedLineEnds.new) }
    let(:renderer) { instance_double(Ruby::Gbc::Ppu::Renderer, catch_up: nil) }
    let(:clock) { instance_double(Ruby::Gbc::Bus) }

    context 'when the PPU draws' do
      before { allow(clock).to receive(:elapsed_dots).and_return(100, 300) }

      it 'changes nothing' do
        video_memory.write(0x8000, 0x12)

        expect(video_memory.read(0x8000)).to eq(0x00)
      end
    end

    # The last machine cycle before mode 3, in which only writes get through.
    context 'when the PPU has already stopped the reads, and not the writes' do
      before { allow(clock).to receive(:elapsed_dots).and_return(456 + 80) }

      it 'changes the memory' do
        video_memory.write(0x8000, 0x12)
        allow(clock).to receive(:elapsed_dots).and_return(456 + 300)

        expect(video_memory.read(0x8000)).to eq(0x12)
      end
    end

    # The picture drawn until now must not have the new byte (#frame_buffer of the PPU has an example).
    context 'when the PPU has lines to draw' do
      before { allow(clock).to receive(:elapsed_dots).and_return(456 + 300) }

      it 'makes it draw them' do
        video_memory.write(0x8000, 0x12)

        expect(renderer).to have_received(:catch_up).with(456 + 300)
      end
    end
  end
end

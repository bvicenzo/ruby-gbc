# frozen_string_literal: true

# https://gbdev.io/pandocs/Accessing_VRAM_and_OAM.html: while the PPU reads OAM, the CPU's writes are ignored, and its
# reads give $FF. That goes for the area after OAM too, which at other times depends on the model:
# https://gbdev.io/pandocs/Memory_Map.html#fea0feff-range
RSpec.describe Ruby::Gbc::Ppu::ObjectMemory do
  describe '#read' do
    subject(:object_memory) { ObjectMemoryBuilder.with(clock:, renderer:, area_after: [*1..96]) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 300) }
    let(:renderer) { instance_double(Ruby::Gbc::Ppu::Renderer, catch_up_with_search: nil) }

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

      it 'gives what the model has in the area after it, which keeps nothing', :aggregate_failures do
        expect(object_memory.read(0xFEA0)).to eq(1)
        expect(object_memory.read(0xFEFF)).to eq(96)
      end
    end
  end

  describe '#write' do
    subject(:object_memory) { ObjectMemoryBuilder.with(clock:, renderer:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus) }
    let(:renderer) { instance_double(Ruby::Gbc::Ppu::Renderer, catch_up_with_search: nil) }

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

    context 'when the memory changes' do
      before { allow(clock).to receive(:elapsed_dots).and_return(300) }

      it 'lets the renderer use the old values first' do
        value_seen = nil
        allow(renderer).to receive(:catch_up_with_search).with(300) { value_seen = object_memory.read(0xFE00) }
        object_memory.write(0xFE00, 0x12)

        expect(value_seen).to eq(0)
      end
    end

    context 'when the memory cannot change' do
      before { allow(clock).to receive(:elapsed_dots).and_return(100) }

      it 'does not make the renderer draw' do
        object_memory.write(0xFE00, 0x12)

        expect(renderer).not_to have_received(:catch_up_with_search)
      end
    end
  end

  # https://gbdev.io/pandocs/OAM_DMA_Transfer.html. All of it happens in VBlank, when the PPU does not use OAM.
  describe '#start_transfer' do
    subject(:object_memory) { ObjectMemoryBuilder.with(clock:, renderer:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus) }
    let(:renderer) { instance_double(Ruby::Gbc::Ppu::Renderer, catch_up_with_search: nil, hide_objects: nil) }

    before do
      allow(clock).to receive(:elapsed_dots).and_return(66_000)
      object_memory.write(0xFE00, 0x12)
    end

    it 'gives $FF after the first dot and until the last, and then what it has' do
      object_memory.start_transfer(66_004, 66_644)

      readings = [66_004, 66_008, 66_644, 66_648].map do |dot|
        allow(clock).to receive(:elapsed_dots).and_return(dot)
        object_memory.read(0xFE00)
      end

      expect(readings).to eq([0x12, 0xFF, 0xFF, 0x12])
    end

    it 'ignores what the CPU writes in that time' do
      object_memory.start_transfer(66_004, 66_644)
      allow(clock).to receive(:elapsed_dots).and_return(66_008)
      object_memory.write(0xFE00, 0x34)
      allow(clock).to receive(:elapsed_dots).and_return(66_648)

      expect(object_memory.read(0xFE00)).to eq(0x12)
    end

    # The dot in which it starts is in the future, and a write until then may still change the picture.
    it 'hides the objects from the PPU in that time, and draws only what comes before now', :aggregate_failures do
      object_memory.start_transfer(66_004, 66_644)

      expect(renderer).to have_received(:catch_up_with_search).with(66_000).twice
      expect(renderer).to have_received(:hide_objects).with(66_004, 66_644)
    end

    it 'keeps giving $FF when another starts before the end' do
      object_memory.start_transfer(66_004, 66_644)
      allow(clock).to receive(:elapsed_dots).and_return(66_104)
      object_memory.start_transfer(66_108, 66_748)

      expect(object_memory.read(0xFE00)).to eq(0xFF)
    end
  end

  # The CPU was at rest, and the DMA waited for it.
  describe '#delay_transfer_end' do
    subject(:object_memory) { ObjectMemoryBuilder.with(clock:, renderer:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 66_000) }
    let(:renderer) { instance_double(Ruby::Gbc::Ppu::Renderer, catch_up_with_search: nil, hide_objects: nil) }

    before { object_memory.start_transfer(66_004, 66_644) }

    it 'hides the memory from the CPU and the PPU until the new end', :aggregate_failures do
      object_memory.delay_transfer_end(67_000)
      allow(clock).to receive(:elapsed_dots).and_return(67_000)

      expect(object_memory.read(0xFE00)).to eq(0xFF)
      expect(renderer).to have_received(:hide_objects).with(66_004, 67_000)
    end
  end

  # The PPU may still need the old bytes for the lines that it did not draw yet.
  describe '#prepare_transfer' do
    subject(:object_memory) { ObjectMemoryBuilder.with(clock:, renderer:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus) }
    let(:renderer) { instance_double(Ruby::Gbc::Ppu::Renderer, catch_up_with_search: nil) }

    it 'draws what comes before that dot' do
      object_memory.prepare_transfer(66_004)

      expect(renderer).to have_received(:catch_up_with_search).with(66_004)
    end
  end

  # One transfer copies the 160 bytes, and may change one of them after that.
  describe '#transfer' do
    subject(:object_memory) { ObjectMemoryBuilder.with(clock:, renderer:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 66_000) }
    let(:renderer) { instance_double(Ruby::Gbc::Ppu::Renderer) }

    it 'puts a byte in a place, from 0 to 159' do
      object_memory.transfer(159, 0x56)

      expect(object_memory.read(0xFE9F)).to eq(0x56)
    end
  end
end

# frozen_string_literal: true

# What is not as on the DMG. Work RAM has wires of its own on the Color
# (https://gbdev.io/pandocs/OAM_DMA_Transfer.html#oam-dma-bus-conflicts). No document has the rest: Gambatte's ROMs
# `oamdma/oamdma_src*_busy*` judge it (plans/28-double-speed.md, decision 7).
RSpec.describe Ruby::Gbc::Cgb::OamDma do
  describe '#write' do
    context 'when the source is past work RAM' do
      subject(:bus) { ScreenlessBus.with({ 0xC000 => [0x77] * 160 }, model: Ruby::Gbc::Cgb) }

      it 'copies $FF, and not the echo of work RAM' do
        bus.write(0xFF46, 0xE0)
        161.times { bus.read(0xFF80) }

        expect([0xFE00, 0xFE9F].map { |address| bus.read(address) }).to eq([0xFF, 0xFF])
      end
    end

    context 'when a bank of work RAM takes the place of the source' do
      subject(:bus) { ScreenlessBus.with({ 0xFF70 => [2], 0xD000 => [0x22] * 160 }, model: Ruby::Gbc::Cgb) }

      before do
        bus.write(0xFF70, 1)
        160.times { |place| bus.write(0xD000 + place, 0x11) }
      end

      # The write to $FF70 is the machine cycle 12. The first byte is copied in the 2.
      it 'copies the bytes that are left from the new bank' do
        bus.write(0xFF46, 0xD0)
        11.times { bus.read(0xFF80) }
        bus.write(0xFF70, 2)
        160.times { bus.read(0xFF80) }

        expect((0xFE09..0xFE0C).map { |address| bus.read(address) }).to eq([0x11, 0x11, 0x22, 0x22])
      end
    end

    context 'when the CPU reads while the source is the cartridge' do
      subject(:bus) do
        ScreenlessBus.with(
          { 0xFF70 => [1], 0xC123 => [0x33], 0xD123 => [0x44], 0x8000 => [0x55] },
          rom: { 0x4000 => [*1..160], 0x5000 => [*1..160] },
          model: Ruby::Gbc::Cgb
        )
      end

      it 'gives the byte that is being copied from the cartridge, and what is there in video RAM' do
        bus.write(0xFF46, 0x40)
        bus.read(0xFF80)

        expect([0x0100, 0x8000].map { |address| bus.read(address) }).to eq([1, 0x55])
      end

      # The DMA has the wire that chooses the bank.
      it 'gives work RAM, of the bank that the source says and not the address' do
        bus.write(0xFF46, 0x40)
        bus.read(0xFF80)

        expect([0xC123, 0xD123].map { |address| bus.read(address) }).to eq([0x33, 0x33])
      end

      it 'gives the other bank if the source says so' do
        bus.write(0xFF46, 0x50)
        bus.read(0xFF80)

        expect([0xC123, 0xD123].map { |address| bus.read(address) }).to eq([0x44, 0x44])
      end
    end

    context 'when the CPU reads while the source is work RAM' do
      subject(:bus) do
        ScreenlessBus.with(
          { 0xC100 => [*1..160], 0x8000 => [0x55] },
          rom: { 0x4000 => [0x66] },
          model: Ruby::Gbc::Cgb
        )
      end

      it 'gives the byte that is being copied only from work RAM' do
        bus.write(0xFF46, 0xC1)
        bus.read(0xFF80)

        expect([0xD000, 0x4000, 0x8000].map { |address| bus.read(address) }).to eq([1, 0x66, 0x55])
      end
    end

    context 'when the CPU reads while the source is video RAM' do
      subject(:bus) { ScreenlessBus.with({ 0x8000 => [*1..160], 0xC000 => [0x77] }, model: Ruby::Gbc::Cgb) }

      it 'gives the byte that is being copied, and leaves 0 in its place in OAM' do
        bus.write(0xFF46, 0x80)
        bus.read(0xFF80)
        copied_byte = bus.read(0x9000)
        160.times { bus.read(0xFF80) }

        expect([copied_byte, bus.read(0xFE00), bus.read(0xFE01)]).to eq([1, 0, 2])
      end

      it 'leaves OAM as it is if somebody only looks at the memory from outside', :aggregate_failures do
        bus.write(0xFF46, 0x80)
        2.times { bus.read(0xFF80) }
        expect(bus.peek(0x9000)).to eq(1)
        160.times { bus.read(0xFF80) }

        expect(bus.read(0xFE00)).to eq(1)
      end

      it 'gives what is there in work RAM' do
        bus.write(0xFF46, 0x80)
        bus.read(0xFF80)

        expect(bus.read(0xC000)).to eq(0x77)
      end
    end

    context 'when the CPU writes while the source is the cartridge' do
      subject(:bus) { ScreenlessBus.with({ 0xC123 => [0] }, rom: { 0x4000 => [*1..160] }, model: Ruby::Gbc::Cgb) }

      it 'puts the byte in OAM if the address is in the cartridge' do
        bus.write(0xFF46, 0x40)
        bus.read(0xFF80)
        bus.write(0x0000, 0xF0)
        160.times { bus.read(0xFF80) }

        expect([0xFE00, 0xFE01].map { |address| bus.read(address) }).to eq([0xF0, 2])
      end

      it 'puts it in the bank of work RAM that the source says, and not in OAM' do
        bus.write(0xFF46, 0x40)
        bus.read(0xFF80)
        bus.write(0xD123, 0xF0)
        160.times { bus.read(0xFF80) }

        expect([0xC123, 0xFE00].map { |address| bus.read(address) }).to eq([0xF0, 1])
      end
    end

    context 'when the CPU writes while the source is work RAM' do
      subject(:bus) { ScreenlessBus.with({ 0xC100 => [0x0F] * 160, 0xC000 => [0x77] }, model: Ruby::Gbc::Cgb) }

      # On the DMG the bits that both bytes have on stay in OAM.
      it 'loses the byte' do
        bus.write(0xFF46, 0xC1)
        bus.read(0xFF80)
        bus.write(0xC000, 0x3C)
        160.times { bus.read(0xFF80) }

        expect([0xC000, 0xFE00].map { |address| bus.read(address) }).to eq([0x77, 0x0F])
      end
    end

    context 'when the CPU writes while the source is video RAM' do
      subject(:bus) { ScreenlessBus.with({ 0x8000 => [*1..160], 0x9000 => [0x77] }, model: Ruby::Gbc::Cgb) }

      it 'leaves 0 in OAM, and nothing in video RAM' do
        bus.write(0xFF46, 0x80)
        bus.read(0xFF80)
        bus.write(0x9000, 0xF0)
        160.times { bus.read(0xFF80) }

        expect([0x9000, 0xFE00, 0xFE01].map { |address| bus.read(address) }).to eq([0x77, 0, 2])
      end
    end
  end

  # A DMA to video RAM puts its bytes on the same wires. Gambatte's `dma/hdma_transition_oamdma_1` and
  # `oamdma/oamdmasrcC000_hdmasrc0000` judge it (plans/29-vram-dma.md, decision 6).
  describe '#video_dma_copied' do
    subject(:dma) { described_class.new(bus:, object_memory:, page: 0) }

    let(:bus) { ScreenlessBus.with({}, model: Ruby::Gbc::Cgb) }
    let(:object_memory) do
      instance_double(Ruby::Gbc::Ppu::ObjectMemory, start_transfer: nil, prepare_transfer: nil, transfer: nil)
    end

    context 'when no OAM DMA runs' do
      before { dma.video_dma_copied(0x4021, 0x99) }

      it('changes nothing') { expect(object_memory).not_to have_received(:transfer) }
    end

    # It copies its first byte in the second machine cycle after the write.
    context 'when an OAM DMA runs' do
      before { dma.write(0xFF46, 0x00) }

      context 'but it copies nothing in that dot' do
        before do
          bus.skip(8 + 2)
          dma.video_dma_copied(0x4021, 0x99)
        end

        it('leaves its bytes alone') { expect(object_memory).not_to have_received(:transfer).with(anything, 0x99) }
      end

      context 'but it has just ended' do
        before do
          bus.skip(8 + (160 * 4))
          dma.video_dma_copied(0x4021, 0x99)
        end

        it('leaves its bytes alone') { expect(object_memory).not_to have_received(:transfer).with(anything, 0x99) }
      end

      context 'and it copies a byte in that dot' do
        before { bus.skip(8) }

        context 'but the low byte of the address is past the end of OAM' do
          before { dma.video_dma_copied(0x40A0, 0x99) }

          it('leaves its bytes alone') { expect(object_memory).not_to have_received(:transfer).with(anything, 0x99) }
        end

        context 'and the low byte of the address is a place in OAM' do
          before { dma.video_dma_copied(0x409F, 0x99) }

          it 'puts the byte of the other DMA there' do
            expect(object_memory).to have_received(:transfer).with(0x9F, 0x99)
          end
        end
      end
    end
  end
end

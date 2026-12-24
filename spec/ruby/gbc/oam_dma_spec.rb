# frozen_string_literal: true

# https://gbdev.io/pandocs/OAM_DMA_Transfer.html, and the table of plans/13-sprites-and-oam-dma.md: the write to $FF46
# is the machine cycle 0, and the bytes are copied in the cycles 2 to 161. Each access takes one machine cycle.
#
# The bytes to copy go up from 1, so a byte tells its place. The LCD is off, so the PPU takes no memory away.
RSpec.describe Ruby::Gbc::OamDma do
  describe '#read' do
    subject(:bus) { ScreenlessBus.with({}) }

    # https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers
    it('is $FF in a DMG that has just started') { expect(bus.read(0xFF46)).to eq(0xFF) }

    # Mooneye's `oam_dma/reg_read`: https://github.com/Gekkio/mooneye-test-suite/tree/main/acceptance/oam_dma
    it 'is the last value written, also while the DMA runs', :aggregate_failures do
      bus.write(0xFF46, 0xC0)

      expect(bus.read(0xFF46)).to eq(0xC0)
      expect(bus.read(0xFF46)).to eq(0xC0)
    end
  end

  describe '#write' do
    context 'when the source is work RAM' do
      subject(:bus) { ScreenlessBus.with({ 0xC100 => [*1..161], 0xFE00 => [0xEE] * 160 }) }

      it 'copies 160 bytes from there to OAM' do
        bus.write(0xFF46, 0xC1)
        161.times { bus.read(0xFF80) }

        expect(Array.new(160) { |place| bus.read(0xFE00 + place) }).to eq([*1..160])
      end

      # Mooneye's `oam_dma_start` and `oam_dma_timing`: https://github.com/Gekkio/mooneye-test-suite/tree/main/acceptance
      it 'hides OAM from the second machine cycle to the 161st' do
        bus.write(0xFF46, 0xC1)

        expect(Array.new(162) { bus.read(0xFE00) }).to eq([0xEE] + ([0xFF] * 160) + [1])
      end

      it 'ignores what the CPU writes to OAM in that time' do
        bus.write(0xFF46, 0xC1)
        bus.read(0xFF80)
        160.times { bus.write(0xFE05, 0xDD) }

        expect(bus.read(0xFE05)).to eq(6)
      end
    end

    context 'when the source is ROM' do
      subject(:bus) { ScreenlessBus.with({}, rom: { 0x7F00 => [*1..160] }) }

      it 'copies from there' do
        bus.write(0xFF46, 0x7F)
        161.times { bus.read(0xFF80) }

        expect([bus.read(0xFE00), bus.read(0xFE9F)]).to eq([1, 160])
      end
    end

    context 'when the source is video RAM' do
      subject(:bus) { ScreenlessBus.with({ 0x8000 => [*1..160] }) }

      it 'copies from there' do
        bus.write(0xFF46, 0x80)
        161.times { bus.read(0xFF80) }

        expect([bus.read(0xFE00), bus.read(0xFE9F)]).to eq([1, 160])
      end
    end

    context 'when the source is the RAM of the cartridge' do
      subject(:bus) { ScreenlessBus.with({ 0xBF00 => [*1..160] }) }

      it 'copies from there' do
        bus.write(0xFF46, 0xBF)
        161.times { bus.read(0xFF80) }

        expect([bus.read(0xFE00), bus.read(0xFE9F)]).to eq([1, 160])
      end
    end

    # Mooneye's `oam_dma/sources-GS`: on the DMG the echo of work RAM does not end at $FDFF for the DMA.
    context 'when the source is past work RAM' do
      subject(:bus) { ScreenlessBus.with({ 0xDE00 => [*1..160], 0xDF00 => [*2..161] }) }

      it 'copies from work RAM, also where the CPU has OAM and the registers', :aggregate_failures do
        bus.write(0xFF46, 0xFE)
        161.times { bus.read(0xFF80) }
        expect([bus.read(0xFE00), bus.read(0xFE9F)]).to eq([1, 160])

        bus.write(0xFF46, 0xFF)
        161.times { bus.read(0xFF80) }
        expect([bus.read(0xFE00), bus.read(0xFE9F)]).to eq([2, 161])
      end
    end

    # Gambatte's `oamdma/oamdma_src*_busy*` judge all that is about conflicts (plan 13, decision 2):
    # https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests/oamdma
    context 'when the CPU reads while the source is on the wires of the cartridge and work RAM' do
      subject(:bus) { ScreenlessBus.with({ 0xC100 => [*1..160], 0x8000 => [0x77], 0xFF80 => [0x88] }) }

      it 'gives the byte that is being copied, from any address on those wires' do
        bus.write(0xFF46, 0xC1)
        bus.read(0xFF80)

        expect([0x0000, 0x7FFF, 0xA000, 0xC000, 0xFDFF].map { |address| bus.read(address) }).to eq([1, 2, 3, 4, 5])
      end

      it 'gives what is there in the first machine cycle, and after the last', :aggregate_failures do
        bus.write(0xFF46, 0xC1)
        expect(bus.read(0xC102)).to eq(3)

        159.times { bus.read(0xFF80) }
        expect(bus.read(0xC102)).to eq(160)
        expect(bus.read(0xC102)).to eq(3)
      end

      it 'gives what is there in video RAM, high RAM and the registers' do
        bus.write(0xFF46, 0xC1)
        bus.read(0xFF80)

        expect([0x8000, 0xFF80, 0xFF46].map { |address| bus.read(address) }).to eq([0x77, 0x88, 0xC1])
      end
    end

    context 'when the CPU reads while the source is video RAM' do
      subject(:bus) { ScreenlessBus.with({ 0x8000 => [*1..160], 0xC000 => [0x77] }, rom: { 0x4000 => [0x66] }) }

      it 'gives the byte that is being copied only from video RAM' do
        bus.write(0xFF46, 0x80)
        bus.read(0xFF80)

        expect([0x9FFF, 0xC000, 0x4000, 0x8000].map { |address| bus.read(address) }).to eq([1, 0x77, 0x66, 4])
      end
    end

    context 'when the CPU writes while the source is ROM' do
      subject(:bus) { ScreenlessBus.with({ 0xC000 => [0x77], 0x8000 => [0] }, rom: { 0x4000 => [*1..160] }) }

      it 'puts the byte in OAM, in the place of the one that is being copied, and not in the memory' do
        bus.write(0xFF46, 0x40)
        bus.read(0xFF80)
        bus.write(0xC000, 0xF0)
        160.times { bus.read(0xFF80) }

        expect([0xC000, 0xFE00, 0xFE01].map { |address| bus.read(address) }).to eq([0x77, 0xF0, 2])
      end

      it 'puts it in a memory that is on the other wires' do
        bus.write(0xFF46, 0x40)
        bus.read(0xFF80)
        bus.write(0x8000, 0xF0)
        160.times { bus.read(0xFF80) }

        expect([0x8000, 0xFE00].map { |address| bus.read(address) }).to eq([0xF0, 1])
      end
    end

    context 'when the CPU writes while the source is work RAM' do
      subject(:bus) { ScreenlessBus.with({ 0xC100 => [0b0000_1111] * 160 }) }

      it 'leaves in OAM the bits that both bytes have on' do
        bus.write(0xFF46, 0xC1)
        bus.read(0xFF80)
        bus.write(0xC000, 0b0011_1100)
        160.times { bus.read(0xFF80) }

        expect([0xC000, 0xFE00].map { |address| bus.read(address) }).to eq([0, 0b0000_1100])
      end
    end

    # Mooneye's `oam_dma_restart`, and Gambatte's `oamdma_src8000_srcchange0000_busyinc`.
    context 'when another starts while one runs' do
      subject(:bus) { ScreenlessBus.with({ 0xC100 => [*1..160], 0x8000 => [*11..170] }) }

      it 'copies one more byte in the first machine cycle, from the new source', :aggregate_failures do
        bus.write(0xFF46, 0xC1)
        5.times { bus.read(0xFF80) }
        bus.write(0xFF46, 0x80)

        expect(bus.read(0x8000)).to eq(11 + 5)
        expect(bus.read(0x8000)).to eq(11)
      end

      it 'keeps OAM hidden until the end of the second' do
        bus.write(0xFF46, 0xC1)
        5.times { bus.read(0xFF80) }
        bus.write(0xFF46, 0x80)

        expect(Array.new(162) { bus.read(0xFE00) }).to eq(([0xFF] * 161) + [11])
      end
    end

    context 'when a whole DMA runs' do
      subject(:bus) { ScreenlessBus.with({}) }

      it 'creates no object' do
        expect do
          bus.write(0xFF46, 0xC1)
          bus.write(0xC000, 1)
          162.times { bus.read(0xC000) }
        end.to allocate_nothing
      end
    end
  end

  # Gambatte's `oamdma/oamdmasrc80_halt_*` judge it (plan 13, decision 3). The CPU has already read the next opcode in
  # the first of the machine cycles at rest, and the DMA goes on in it.
  describe '#wait' do
    context 'when the CPU rests a machine cycle at a time' do
      subject(:bus) { ScreenlessBus.with({ 0xC100 => [*1..160] }) }

      it 'does not copy after the first, until the CPU uses the bus again' do
        bus.write(0xFF46, 0xC1)
        bus.read(0xFF80)
        10.times { bus.rest }

        expect(bus.read(0xC000)).to eq(2)
      end

      it 'counts a first one in each rest' do
        bus.write(0xFF46, 0xC1)
        bus.read(0xFF80)
        10.times { bus.rest }
        bus.read(0xFF80)
        10.times { bus.rest }

        expect(bus.read(0xC000)).to eq(4)
      end

      it 'does not mind who looks at the memory from outside' do
        bus.write(0xFF46, 0xC1)
        bus.read(0xFF80)
        10.times do
          bus.rest
          bus.peek(0xFF80)
        end

        expect(bus.read(0xC000)).to eq(2)
      end
    end

    context 'when the CPU rests until an event' do
      subject(:bus) { ScreenlessBus.with({ 0xC100 => [*1..160], 0xFE00 => [0xEE] }) }

      it 'does not copy in all that time but the first machine cycle' do
        bus.write(0xFF46, 0xC1)
        bus.read(0xFF80)
        bus.idle_until(bus.elapsed_dots + 4000)

        expect(bus.read(0xC000)).to eq(2)
      end

      it 'keeps OAM hidden until the end of the copy' do
        bus.write(0xFF46, 0xC1)
        bus.read(0xFF80)
        bus.idle_until(bus.elapsed_dots + 4000)

        expect(Array.new(160) { bus.read(0xFE00) }).to eq(([0xFF] * 159) + [1])
      end
    end
  end
end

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

    # No DMA ran before this one, and the console has been on for less time than one takes.
    context 'when the console has just started' do
      subject(:bus) { ScreenlessBus.with({}, rom: { 0x4000 => [0x12] * 160 }) }

      it 'copies nothing in the first machine cycle either' do
        bus.write(0xFF46, 0x40)

        expect(bus.read(0xFE9F)).to eq(0)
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

    # https://gbdev.io/pandocs/OAM_DMA_Transfer.html#oam-dma-bus-conflicts: there work RAM is on wires of its own.
    context 'when the CPU of a Color reads while the source is the cartridge' do
      subject(:bus) { ScreenlessBus.with({ 0xC000 => [0x77] }, rom: { 0x4000 => [*1..160] }, model: Ruby::Gbc::Cgb) }

      it 'gives the byte that is being copied from the cartridge, and what is there in work RAM' do
        bus.write(0xFF46, 0x40)
        bus.read(0xFF80)

        expect([0x0000, 0xC000, 0xA000].map { |address| bus.read(address) }).to eq([1, 0x77, 3])
      end
    end

    context 'when the CPU of a Color reads while the source is work RAM' do
      subject(:bus) { ScreenlessBus.with({ 0xC100 => [*1..160] }, rom: { 0x4000 => [0x66] }, model: Ruby::Gbc::Cgb) }

      it 'gives the byte that is being copied from work RAM, and what is there in the cartridge' do
        bus.write(0xFF46, 0xC1)
        bus.read(0xFF80)

        expect([0xC000, 0x4000, 0xFDFF].map { |address| bus.read(address) }).to eq([1, 0x66, 3])
      end
    end

    # An interrupt that comes right after the write: https://gbdev.io/pandocs/OAM_DMA_Transfer.html#interrupts
    context 'when the CPU is busy inside before it reads' do
      subject(:bus) { ScreenlessBus.with({ 0xC100 => [*1..160] }) }

      it 'gives the byte that is being copied by then' do
        bus.write(0xFF46, 0xC1)
        3.times { bus.idle }

        expect(bus.read(0xC000)).to eq(3)
      end
    end

    context 'when somebody looks at the memory from outside in the first machine cycle' do
      subject(:bus) { ScreenlessBus.with({ 0xC100 => [*1..160], 0xC000 => [0x77] }) }

      it 'shows what is there' do
        bus.write(0xFF46, 0xC1)
        bus.read(0xFF80)

        expect(bus.peek(0xC000)).to eq(0x77)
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

    context 'when the CPU writes while the source is the RAM of the cartridge' do
      subject(:bus) { ScreenlessBus.with({ 0xA100 => [0b0000_1111] * 160 }) }

      it 'puts the byte in OAM as it is' do
        bus.write(0xFF46, 0xA1)
        bus.read(0xFF80)
        bus.write(0xC000, 0b0011_1100)
        160.times { bus.read(0xFF80) }

        expect([0xC000, 0xFE00].map { |address| bus.read(address) }).to eq([0, 0b0011_1100])
      end
    end

    # The console starts 60 dots before the line 0, so the dot 616 is in the mode 3 of the line 1, and the last read in
    # the mode 0 of the line 2. The lock of video RAM is for the CPU. SameBoy does the same (read_vram,
    # https://github.com/LIJI32/SameBoy/blob/master/Core/memory.c).
    context 'when the source is video RAM and the PPU is drawing' do
      subject(:bus) { Ruby::Gbc::Console.new(cartridge:).bus }

      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

      it 'copies what is there' do
        bus.write(0x8000, 0x12)
        bus.idle_until(616)
        bus.write(0xFF46, 0x80)
        161.times { bus.read(0xFF80) }

        expect(bus.read(0xFE00)).to eq(0x12)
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

    # The object 10 is in the line 1, and the PPU looks at it in the dot 23 of the line, before the DMA starts. Its
    # tile, the byte 42, is copied in the machine cycle 44, after the line started to be drawn.
    context 'when the table changes after a line used it' do
      subject(:frame) { InterruptedFrame.new(objects: { 10 => [16 + 1, 8, 1, 0] }) }

      it 'leaves the line as it was when the CPU spoils a byte' do
        frame.go_to(line: 1, dot: 20)
        frame.bus.write(0xFF46, 0xC1)
        43.times { frame.bus.read(0xFF80) }
        frame.bus.write(0xC000, 0)

        expect(frame.finish[160, 8]).to all(eq(1))
      end

      it 'leaves the line as it was when another DMA starts' do
        frame.go_to(line: 1, dot: 20)
        frame.bus.write(0xFF46, 0xC1)
        30.times { frame.bus.read(0xFF80) }
        frame.bus.write(0xFF46, 0xC2)

        expect(frame.finish[160, 8]).to all(eq(1))
      end
    end

    # The PPU reads the object, whose first column is the 158 of the line 1, while the DMA starts. To say when mode 0
    # comes, it draws up to some dots ahead.
    context 'when the PPU draws ahead while it starts' do
      # With no look ahead, and with one after each instruction. The attributes are read some dots after the DMA starts,
      # or just after it.
      subject(:pictures) do
        [0, 1].map do |looks|
          [240, 244].map do |first_dot|
            frame = InterruptedFrame.new(objects: { 0 => [16 + 1, 166, 1, 0] })
            frame.bus.write(0xFF41, 0b0000_1000)
            frame.go_to(line: 1, dot: first_dot)
            frame.bus.write(0xFF46, 0xC2)
            frame.bus.read(0xFF80)
            looks.times { frame.look_ahead }
            frame.bus.idle
            looks.times { frame.look_ahead }
            20.times { frame.bus.read(0xFF80) }
            frame.finish[160, 160]
          end
        end
      end

      it('gives the same picture as if it did not') { expect(pictures.first).to eq(pictures.last) }
    end

    context 'when a whole DMA runs' do
      subject(:bus) { ScreenlessBus.with({}) }

      # The first one does not do all that the others do, so it is not one of the two that the matcher runs.
      it 'creates no object' do
        whole_dma = -> {
          bus.write(0xFF46, 0xC1)
          bus.write(0xC000, 1)
          162.times { bus.read(0xC000) }
        }
        whole_dma.call

        expect { whole_dma.call }.to allocate_nothing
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

    # The first machine cycle at rest copies the last byte, and the DMA does not get to let OAM go.
    context 'when the CPU goes to rest one machine cycle before the end' do
      subject(:bus) { ScreenlessBus.with({ 0xC100 => [*1..160] }) }

      it 'keeps OAM hidden all that time' do
        bus.write(0xFF46, 0xC1)
        160.times { bus.read(0xFF80) }
        10.times { bus.rest }

        expect(bus.peek(0xFE00)).to eq(0xFF)
      end

      it 'does the same if somebody looked at the memory from outside', :aggregate_failures do
        bus.write(0xFF46, 0xC1)
        160.times { bus.read(0xFF80) }
        bus.rest
        bus.peek(0xFF80)
        10.times { bus.rest }

        expect(bus.peek(0xFE00)).to eq(0xFF)
      end
    end

    context 'when the DMA ended before the CPU goes to rest' do
      subject(:bus) { ScreenlessBus.with({ 0xC100 => [*1..160] }) }

      it 'leaves OAM free' do
        bus.write(0xFF46, 0xC1)
        162.times { bus.read(0xFF80) }
        10.times { bus.rest }

        expect(bus.peek(0xFE00)).to eq(1)
      end
    end

    # The rest goes from the line 2 to the line 11, and the PPU draws them later.
    context 'when the DMA ended before the CPU goes to rest and the lines after it have objects' do
      subject(:frame) { InterruptedFrame.new(objects: { 0 => [16 + 6, 8, 1, 0] }) }

      it 'does not hide the objects from the PPU' do
        frame.go_to(line: 1, dot: 20)
        frame.bus.write(0xFF46, 0xC1)
        162.times { frame.bus.read(0xFF80) }
        1000.times { frame.bus.rest }

        expect(frame.finish[6 * 160, 8]).to all(eq(1))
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

  describe '#source_changed' do
    subject(:dma) { described_class.new(bus:, object_memory:, page: 0) }

    let(:bus) { ScreenlessBus.with({ 0xC100 => [*1..160] }) }
    let(:object_memory) do
      instance_double(Ruby::Gbc::Ppu::ObjectMemory, start_transfer: nil, prepare_transfer: nil, transfer: nil)
    end

    context 'when none runs' do
      it 'copies nothing' do
        dma.source_changed

        expect(object_memory).not_to have_received(:transfer)
      end
    end

    # The first byte is copied in the machine cycle 2, so the 159th is in the 160.
    context 'when only the last byte is left' do
      before do
        dma.write(0xFF46, 0xC1)
        160.times { bus.idle }
        dma.catch_up(bus.elapsed_dots)
      end

      it 'copies it again' do
        dma.source_changed

        expect(object_memory).to have_received(:transfer).with(159, 160).twice
      end
    end
  end

  # A byte takes a machine cycle at any speed: https://gbdev.io/pandocs/CGB_Registers.html#ff4d--spd-cgb-mode-only-prepare-speed-switch
  describe '#speed_changed' do
    subject(:dma) { described_class.new(bus:, object_memory:, page: 0) }

    let(:bus) { ScreenlessBus.with({ 0xC100 => [*1..160] }, model: Ruby::Gbc::Cgb) }
    let(:object_memory) do
      instance_double(
        Ruby::Gbc::Ppu::ObjectMemory,
        start_transfer: nil,
        prepare_transfer: nil,
        transfer: nil,
        delay_transfer_end: nil
      )
    end

    context 'when none runs' do
      it 'has nothing to end sooner' do
        bus.speed_changed(double: true)
        dma.speed_changed(double: true)

        expect(object_memory).not_to have_received(:delay_transfer_end)
      end
    end

    # The write is the machine cycle 0, and the first byte is copied in the 2.
    context 'when one runs' do
      before do
        dma.write(0xFF46, 0xC1)
        11.times { bus.idle }
      end

      it 'copies the 150 bytes that are left in 2 dots each' do
        bus.speed_changed(double: true)
        dma.speed_changed(double: true)

        expect(object_memory).to have_received(:delay_transfer_end).with(bus.elapsed_dots + (150 * 2))
      end
    end

    context 'when one starts after the change' do
      before do
        bus.speed_changed(double: true)
        dma.speed_changed(double: true)
      end

      it 'takes 161 machine cycles of 2 dots' do
        dma.write(0xFF46, 0xC1)

        expect(object_memory).to have_received(:start_transfer).with(bus.elapsed_dots + 2, bus.elapsed_dots + (161 * 2))
      end
    end
  end
end

# frozen_string_literal: true

# https://gbdev.io/pandocs/VDMA.html, and, for what it does not say, plans/29-vram-dma.md, decisions 4 and 5. Here every
# line ends 254 dots after its start, so the HBlank of the DMA starts at the dot 256. The deadline comes a dot before it,
# which is the first dot in which a line can end.
RSpec.describe Ruby::Gbc::Cgb::VideoDma do
  describe '#read' do
    subject(:dma) { described_class.new(bus:, interrupts:, timing:, copier:) }

    let(:bus) { ScreenlessBus.with({}, model: Ruby::Gbc::Cgb).tap { |bus| bus.skip(-bus.elapsed_dots) } }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }
    let(:timing) { Ruby::Gbc::Cgb::FrameTiming.new(position: 0, renderer: FixedLineEnds.new(254)) }
    let(:copier) do
      instance_double(Ruby::Gbc::Cgb::BlockCopier, copy_block: nil, past_the_end?: false, write: nil)
    end

    context 'when the address is of a half of the source or of the destination' do
      it 'gives $FF, because they are only for writing' do
        expect((0xFF51..0xFF54).map { |address| dma.read(address) }).to eq([0xFF] * 4)
      end
    end

    context 'when nothing was ever copied' do
      it { expect(dma.read(0xFF55)).to eq(0xFF) }
    end

    context 'when an HDMA waits for its first HBlank' do
      before { dma.write(0xFF55, 0x85) }

      it('gives the blocks that are left, minus 1, with the bit 7 off') { expect(dma.read(0xFF55)).to eq(0x05) }
    end

    context 'when an HDMA has copied a block' do
      before do
        dma.write(0xFF55, 0x85)
        dma.catch_up(256)
        dma.run
      end

      it('gives one block less') { expect(dma.read(0xFF55)).to eq(0x04) }
    end

    context 'when an HDMA has copied its last block' do
      before do
        dma.write(0xFF55, 0x80)
        dma.catch_up(256)
        dma.run
      end

      it { expect(dma.read(0xFF55)).to eq(0xFF) }
    end

    context 'when a program gave an HDMA up' do
      before do
        dma.write(0xFF55, 0x85)
        dma.write(0xFF55, 0x03)
      end

      # Pan Docs says that the low 7 bits are the blocks that were left. SameBoy and Gambatte take them from the value
      # that was written, and so do we (plans/29-vram-dma.md, decision 8).
      it('gives the length that was written, with the bit 7 on') { expect(dma.read(0xFF55)).to eq(0x83) }
    end
  end

  describe '#write' do
    subject(:dma) { described_class.new(bus:, interrupts:, timing:, copier:) }

    let(:bus) { ScreenlessBus.with({}, model: Ruby::Gbc::Cgb).tap { |bus| bus.skip(-bus.elapsed_dots) } }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }
    let(:timing) { Ruby::Gbc::Cgb::FrameTiming.new(position: 0, renderer: FixedLineEnds.new(254)) }
    let(:copier) do
      instance_double(Ruby::Gbc::Cgb::BlockCopier, copy_block: nil, past_the_end?: false, write: nil)
    end

    context 'when the address is of a half of the source or of the destination' do
      before { dma.write(0xFF53, 0x98) }

      it 'gives it to who copies, and starts nothing', :aggregate_failures do
        expect(copier).to have_received(:write).with(0xFF53, 0x98)
        expect(dma).not_to be_requested
      end
    end

    context 'when the bit 7 is off' do
      before { dma.write(0xFF55, 0x02) }

      it 'asks for the whole copy now', :aggregate_failures do
        expect(interrupts.next_deadline).to eq(0)
        expect(dma).to be_requested
        dma.run
        expect(copier).to have_received(:copy_block).exactly(3).times
      end
    end

    context 'when the bit 7 is off and an HDMA runs' do
      before do
        dma.write(0xFF55, 0x82)
        dma.write(0xFF55, 0x02)
      end

      it 'gives the HDMA up, and copies nothing', :aggregate_failures do
        expect(dma).not_to be_requested
        expect(dma.deadline).to eq(Ruby::Gbc::NEVER)
      end
    end

    context 'when the bit 7 is on' do
      context 'and it is no HBlank' do
        before { dma.write(0xFF55, 0x82) }

        it 'waits for the next one', :aggregate_failures do
          expect(dma).not_to be_requested
          expect(dma.deadline).to eq(255)
        end
      end

      # "Starting a HDMA during HBlank immediately performs the first copy". The CPU makes way 4 dots after the write.
      context 'and an HBlank starts within the next machine cycle' do
        before do
          bus.skip(252)
          dma.write(0xFF55, 0x82)
        end

        it('asks for a block now') { expect(dma).to be_requested }
      end

      context 'and the HBlank starts a dot too late for that' do
        before do
          bus.skip(251)
          dma.write(0xFF55, 0x82)
        end

        it('waits for it') { expect(dma).not_to be_requested }
      end

      context 'and the HBlank ends within the next machine cycle' do
        before do
          bus.skip(456 - 3)
          dma.write(0xFF55, 0x82)
        end

        it('waits for the next one') { expect(dma).not_to be_requested }
      end

      # The line 144 starts at the dot 65 664, and the next frame at the 70 224.
      context 'and it is VBlank' do
        before do
          bus.skip(65_664 + 300)
          dma.write(0xFF55, 0x82)
        end

        it 'waits for the first line of the next frame', :aggregate_failures do
          expect(dma).not_to be_requested
          expect(dma.deadline).to eq(70_224 + 255)
        end
      end

      # "Starting a HDMA while the LCD is off immediately performs one copy, and no more until the LCD is turned back
      # on".
      context 'and the LCD is off' do
        before do
          timing.stop
          dma.write(0xFF55, 0x82)
        end

        it 'asks for one block, and no more', :aggregate_failures do
          expect(dma).to be_requested
          dma.run
          expect(copier).to have_received(:copy_block).once
          expect(dma.deadline).to eq(Ruby::Gbc::NEVER)
        end
      end

      context 'and an HDMA runs already' do
        before do
          dma.write(0xFF55, 0x82)
          bus.skip(300)
          dma.catch_up
          dma.run
          dma.write(0xFF55, 0x87)
        end

        it 'changes only how many blocks are left', :aggregate_failures do
          expect(dma).not_to be_requested
          expect(dma.read(0xFF55)).to eq(0x07)
        end
      end
    end
  end

  describe '#catch_up' do
    subject(:dma) { described_class.new(bus:, interrupts:, timing:, copier:) }

    let(:bus) { ScreenlessBus.with({}, model: Ruby::Gbc::Cgb).tap { |bus| bus.skip(-bus.elapsed_dots) } }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }
    let(:timing) { Ruby::Gbc::Cgb::FrameTiming.new(position: 0, renderer:) }
    let(:renderer) { FixedLineEnds.new(254) }
    let(:copier) { instance_double(Ruby::Gbc::Cgb::BlockCopier, copy_block: nil, past_the_end?: false) }

    before { dma.write(0xFF55, 0x82) }

    context 'when the HBlank has not started' do
      before { dma.catch_up(255) }

      it { expect(dma).not_to be_requested }
    end

    context 'when the HBlank starts' do
      before { dma.catch_up(256) }

      it { expect(dma).to be_requested }
    end

    context 'when the line turns out to be longer than it could be' do
      before do
        allow(renderer).to receive(:earliest_line_end).and_return(250, 260)
        allow(renderer).to receive(:line_drawn?).and_return(false)
        dma.write(0xFF55, 0x82)
        dma.catch_up(256)
      end

      it 'waits for its end', :aggregate_failures do
        expect(dma).not_to be_requested
        expect(dma.deadline).to eq(262)
      end
    end
  end

  describe '#run' do
    subject(:dma) { described_class.new(bus:, interrupts:, timing:, copier:) }

    let(:bus) { ScreenlessBus.with({}, model: Ruby::Gbc::Cgb).tap { |bus| bus.skip(-bus.elapsed_dots) } }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }
    let(:timing) { Ruby::Gbc::Cgb::FrameTiming.new(position: 0, renderer: FixedLineEnds.new(254)) }
    let(:copier) { instance_double(Ruby::Gbc::Cgb::BlockCopier, past_the_end?: false) }

    context 'when the destination goes past the end' do
      before do
        allow(copier).to receive(:copy_block)
        allow(copier).to receive(:past_the_end?).and_return(false, true)
        dma.write(0xFF55, 0x07)
        dma.run
      end

      it 'copies nothing more, and says how much was left', :aggregate_failures do
        expect(copier).to have_received(:copy_block).twice
        expect(dma.read(0xFF55)).to eq(0x85)
      end
    end

    context 'when a block of an HDMA is copied' do
      before do
        allow(copier).to receive(:copy_block) { bus.skip(32) }
        dma.write(0xFF55, 0x82)
        bus.skip(256)
        dma.catch_up
        dma.run
      end

      it 'asks for nothing more in this HBlank, and waits for the next', :aggregate_failures do
        expect(copier).to have_received(:copy_block).once
        expect(dma).not_to be_requested
        expect(dma.deadline).to eq(456 + 255)
      end
    end

    # The CPU looks at the interrupts a machine cycle ahead, and here the time passed without it.
    context 'when a device requests an interrupt meanwhile' do
      let(:device) { instance_double(Ruby::Gbc::Timer, deadline: Ruby::Gbc::NEVER, catch_up: nil) }

      before do
        allow(copier).to receive(:copy_block) { bus.skip(32) }
        interrupts.attach(device)
        dma.write(0xFF55, 0x00)
        dma.run
      end

      it('lets it, until the next look of the CPU') { expect(device).to have_received(:catch_up).with(32 + 4) }
    end
  end

  # Gambatte's `dma/hdma_transition_*halt*` and SameBoy's `allow_hdma_on_wake` have the rest that Pan Docs does not.
  describe '#cpu_wakes' do
    subject(:dma) { described_class.new(bus:, interrupts:, timing:, copier:) }

    let(:bus) { ScreenlessBus.with({}, model: Ruby::Gbc::Cgb).tap { |bus| bus.skip(-bus.elapsed_dots) } }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }
    let(:timing) { Ruby::Gbc::Cgb::FrameTiming.new(position: 0, renderer: FixedLineEnds.new(254)) }
    let(:copier) { instance_double(Ruby::Gbc::Cgb::BlockCopier, copy_block: nil, past_the_end?: false) }

    context 'when no HDMA runs' do
      before do
        dma.cpu_rests(100)
        dma.cpu_wakes(300)
      end

      it('asks for nothing') { expect(dma).not_to be_requested }
    end

    context 'when the LCD is off' do
      before do
        timing.stop
        dma.write(0xFF55, 0x82)
        dma.run
        dma.cpu_rests(100)
        dma.cpu_wakes(300)
      end

      it('asks for nothing, because there are no HBlanks') { expect(dma).not_to be_requested }
    end

    context 'when a block was about to be copied as the CPU went to rest' do
      before { dma.write(0xFF55, 0x82) }

      it 'waits, and is asked for now, whenever that is', :aggregate_failures do
        dma.cpu_rests(256)
        expect(dma).to have_attributes(waiting?: true, requested?: false)

        dma.cpu_wakes(500)
        expect(dma).to have_attributes(waiting?: false, requested?: true)
      end
    end

    context 'when the CPU went to rest before an HBlank' do
      before do
        dma.write(0xFF55, 0x82)
        dma.cpu_rests(255)
      end

      context 'and still rests' do
        it 'waits for nothing', :aggregate_failures do
          expect(dma).to have_attributes(waiting?: false, requested?: false)
          expect(dma.deadline).to eq(Ruby::Gbc::NEVER)
        end
      end

      context 'and wakes up in no HBlank' do
        before { dma.cpu_wakes(456 + 100) }

        it 'waits for the next one', :aggregate_failures do
          expect(dma).not_to be_requested
          expect(dma.deadline).to eq(456 + 255)
        end
      end

      context 'and wakes up in one' do
        before { dma.cpu_wakes(456 + 300) }

        it('asks for a block now') { expect(dma).to be_requested }
      end
    end

    context 'when the CPU went to rest in an HBlank whose block was copied' do
      before do
        dma.write(0xFF55, 0x82)
        bus.skip(256)
        dma.catch_up
        dma.run
        dma.cpu_rests(300)
        dma.cpu_wakes(456 + 300)
      end

      it('asks for nothing, even in another HBlank') { expect(dma).not_to be_requested }
    end
  end

  # Gambatte's `dma/hdma_transition_speedchange_*` judge it, and nobody documents it.
  describe '#speed_changed' do
    subject(:dma) { described_class.new(bus:, interrupts:, timing:, copier:) }

    let(:bus) { ScreenlessBus.with({}, model: Ruby::Gbc::Cgb).tap { |bus| bus.skip(-bus.elapsed_dots) } }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }
    let(:timing) { Ruby::Gbc::Cgb::FrameTiming.new(position: 0, renderer: FixedLineEnds.new(254)) }
    let(:copier) do
      instance_double(Ruby::Gbc::Cgb::BlockCopier, copy_block: nil, copy_block_at_once: nil, past_the_end?: false)
    end

    before { dma.write(0xFF55, 0x82) }

    context 'when no block waits' do
      it 'changes nothing', :aggregate_failures do
        dma.speed_changed(double: true)

        expect(copier).not_to have_received(:copy_block_at_once)
        expect(dma.read(0xFF55)).to eq(0x02)
      end
    end

    context 'when a block waits and the speed is the normal one again' do
      it 'keeps it waiting', :aggregate_failures do
        dma.cpu_rests(256)
        dma.speed_changed(double: false)

        expect(copier).not_to have_received(:copy_block_at_once)
        expect(dma).to be_waiting
      end
    end

    context 'when a block waits and the speed doubles' do
      it 'copies it in the pause, and ends the HDMA without counting it', :aggregate_failures do
        dma.cpu_rests(256)
        dma.speed_changed(double: true)

        expect(copier).to have_received(:copy_block_at_once).once
        expect(dma).not_to be_waiting
        expect(dma.read(0xFF55)).to eq(0x82)
      end
    end
  end

  # SameSuite's `dma/hdma_lcd_off` and Gambatte's `dma/hdma_lcdc_off*` judge it.
  describe '#lcd_stopped' do
    subject(:dma) { described_class.new(bus:, interrupts:, timing:, copier:) }

    let(:bus) { ScreenlessBus.with({}, model: Ruby::Gbc::Cgb).tap { |bus| bus.skip(-bus.elapsed_dots) } }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }
    let(:timing) { Ruby::Gbc::Cgb::FrameTiming.new(position: 0, renderer: FixedLineEnds.new(254)) }
    let(:copier) { instance_double(Ruby::Gbc::Cgb::BlockCopier, copy_block: nil, past_the_end?: false) }

    before { timing.stop }

    context 'when no HDMA runs' do
      before { dma.lcd_stopped }

      it { expect(dma).not_to be_requested }
    end

    context 'when an HDMA runs' do
      before do
        dma.write(0xFF55, 0x82)
        dma.run
        dma.lcd_stopped
      end

      it 'asks for one block, and no more', :aggregate_failures do
        expect(dma).to be_requested
        dma.run
        expect(dma.deadline).to eq(Ruby::Gbc::NEVER)
      end
    end
  end

  describe '#lcd_started' do
    subject(:dma) { described_class.new(bus:, interrupts:, timing:, copier:) }

    let(:bus) { ScreenlessBus.with({}, model: Ruby::Gbc::Cgb).tap { |bus| bus.skip(-bus.elapsed_dots) } }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }
    let(:timing) { Ruby::Gbc::Cgb::FrameTiming.new(position: 0, renderer: FixedLineEnds.new(254)) }
    let(:copier) { instance_double(Ruby::Gbc::Cgb::BlockCopier, copy_block: nil, past_the_end?: false) }

    context 'when an HDMA runs' do
      before do
        timing.stop
        dma.write(0xFF55, 0x82)
        dma.run
        timing.start(1000)
        dma.lcd_started(1000)
      end

      it('waits for the first HBlank') { expect(dma.deadline).to be_between(1000 + 250, 1000 + 256) }
    end
  end
end

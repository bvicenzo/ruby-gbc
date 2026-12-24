# frozen_string_literal: true

# The register STAT, and the interrupt that its sources share: https://gbdev.io/pandocs/STAT.html and
# https://gbdev.io/pandocs/Interrupt_Sources.html#int-48--stat-interrupt.
#
# The machine cycle of the requests of LYC, mode 1 and mode 2 is that of TCAGBD, 8.9 to 8.11
# (https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf), but for mode 2 in VBlank (plan 10,
# decision 6). For mode 0, and for the dot within the cycle, the source is SameBoy
# (https://github.com/LIJI32/SameBoy/blob/master/Core/display.c), corrected by the test ROMs (plan 10, decision 4).
RSpec.describe Ruby::Gbc::Ppu::StatInterrupt do
  describe '#read' do
    subject(:stat) { described_class.new(timing:, interrupts: Ruby::Gbc::InterruptController.new) }

    let(:timing) { Ruby::Gbc::Ppu::FrameTiming.new(position: 0, renderer: FixedLineEnds.new(254)) }

    # "Bit 7 is unused and always returns '1'": TCAGBD, 8.5.
    context 'when no source is selected' do
      before { stat.compare_with(0, 7) }

      it 'has the bit 7 on, and the mode', :aggregate_failures do
        expect(stat.read(456 + 4)).to eq(0b1000_0010)
        expect(stat.read(456 + 84)).to eq(0b1000_0011)
        expect(stat.read((144 * 456) + 4)).to eq(0b1000_0001)
      end
    end

    context 'when sources were selected' do
      before { stat.compare_with(0, 7) }

      it 'has them, and nothing else of what was written' do
        stat.write(0, 0b1101_0111)

        expect(stat.read(456 + 256)).to eq(0b1101_0000)
      end
    end

    context 'when the line is that of LYC' do
      before { stat.compare_with(0, 2) }

      it 'has the bit 2 on, but for the 4 dots in which nothing is compared', :aggregate_failures do
        expect(stat.read((2 * 456) + 3)).to eq(0b1000_0000)
        expect(stat.read((2 * 456) + 4)).to eq(0b1000_0110)
        expect(stat.read(3 * 456)).to eq(0b1000_0000)
      end
    end

    # "The bit should be retained and not reset to 0. Changing LYC should not have an effect": Mooneye's `stat_lyc_onoff`.
    context 'when the LCD was turned off in the line of LYC' do
      before do
        stat.compare_with(0, 2)
        stat.lcd_stopped((2 * 456) + 100)
        timing.stop
      end

      it 'keeps the bit 2, even if LYC changes', :aggregate_failures do
        expect(stat.read(5000)).to eq(0b1000_0100)
        stat.compare_with(5000, 9)
        expect(stat.read(5000)).to eq(0b1000_0100)
      end
    end
  end

  describe '#deadline' do
    subject(:stat) { described_class.new(timing:, interrupts: Ruby::Gbc::InterruptController.new) }

    let(:timing) { Ruby::Gbc::Ppu::FrameTiming.new(position: 0, renderer: FixedLineEnds.new(254)) }

    context 'when no source is selected' do
      it { expect(stat.deadline).to eq(Ruby::Gbc::NEVER) }
    end

    context 'when the LCD is off' do
      before do
        stat.lcd_stopped(0)
        timing.stop
        stat.write(0, 0b0111_1000)
      end

      it { expect(stat.deadline).to eq(Ruby::Gbc::NEVER) }
    end

    context 'when the source is mode 0' do
      it 'is the first dot in which it may come, in this line or in the next that is drawn', :aggregate_failures do
        stat.write(100, 0b0000_1000)
        expect(stat.deadline).to eq(254)
        stat.write(300, 0b0000_1000)
        expect(stat.deadline).to eq(456 + 254)
        stat.write((143 * 456) + 300, 0b0000_1000)
        expect(stat.deadline).to eq(70_224 + 254)
      end
    end

    context 'when the source is mode 1' do
      before { stat.write(0, 0b0001_0000) }

      it('is VBlank') { expect(stat.deadline).to eq((144 * 456) + 2) }
    end

    context 'when the source is mode 2' do
      it 'is the start of each line that is drawn, and VBlank', :aggregate_failures do
        stat.write(100, 0b0010_0000)
        expect(stat.deadline).to eq(456)
        stat.write((143 * 456) + 300, 0b0010_0000)
        expect(stat.deadline).to eq((144 * 456) - 1)
        stat.write(150 * 456, 0b0010_0000)
        expect(stat.deadline).to eq(70_224 + 1)
        stat.write(70_224, 0b0010_0000)
        expect(stat.deadline).to eq(70_224 + 1)
      end
    end

    context 'when the source is LYC' do
      it 'is when the line starts to be compared', :aggregate_failures do
        stat.write(100, 0b0100_0000)
        expect(stat.deadline).to eq((153 * 456) + 9)
        stat.compare_with(100, 5)
        expect(stat.deadline).to eq((5 * 456) + 1)
        stat.compare_with(100, 153)
        expect(stat.deadline).to eq((153 * 456) + 1)
      end
    end

    context 'when the source is LYC, and there is no such line' do
      before do
        stat.write(100, 0b0100_0000)
        stat.compare_with(100, 154)
      end

      it { expect(stat.deadline).to eq(Ruby::Gbc::NEVER) }
    end

    context 'when there are several sources' do
      before { stat.write(100, 0b0010_1000) }

      it('is the nearest') { expect(stat.deadline).to eq(254) }
    end
  end

  describe '#catch_up' do
    subject(:stat) { described_class.new(timing:, interrupts:) }

    let(:timing) { Ruby::Gbc::Ppu::FrameTiming.new(position: 0, renderer: FixedLineEnds.new(254)) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }

    before { stat.compare_with(0, 200) }

    context 'when the deadline did not come' do
      before { stat.write(100, 0b0000_1000) }

      it 'requests nothing' do
        stat.catch_up(254)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
      end
    end

    context 'when the deadline came' do
      before { stat.write(100, 0b0000_1000) }

      it 'requests the interrupt, and waits for the next line', :aggregate_failures do
        stat.catch_up(255)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
        expect(stat.deadline).to eq(456 + 254)
      end
    end

    # The scroll, the window and the objects make a line longer, and nobody knows it before it is drawn.
    context 'when the line goes on after the first dot in which mode 0 could come' do
      let(:long_lines) { Ruby::Gbc::Ppu::FrameTiming.new(position: 0, renderer: FixedLineEnds.new(270)) }

      it 'requests nothing then, and waits for the end that the renderer sees', :aggregate_failures do
        patient_stat = described_class.new(timing: long_lines, interrupts:)
        patient_stat.compare_with(0, 200)
        patient_stat.write(100, 0b0000_1000)

        expect { patient_stat.catch_up(254) }.not_to(change { interrupts.read(0xFF0F) }.from(0xE0))
        expect(patient_stat.deadline).to eq(271)
        expect { patient_stat.catch_up(271) }.to change { interrupts.read(0xFF0F) }.to(0xE2)
      end
    end

    # "the STAT interrupt line won't have a chance to go low between them": STAT blocking, in Pan Docs.
    context 'when the line was already high because of another source' do
      before do
        stat.write(100, 0b0010_1000)
        stat.catch_up(255)
        interrupts.write(0xFF0F, 0)
      end

      it 'requests nothing', :aggregate_failures do
        stat.catch_up(456)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
        expect(stat.deadline).to eq(456 + 254)
      end
    end

    # Mode 0 leaves the wire just before the comparison takes it. Gambatte's `lycEnable/ff41_disable_3` judges it:
    # https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test
    context 'when mode 0 ends, and the next line is that of LYC' do
      before do
        stat.compare_with(0, 3)
        stat.write((2 * 456) + 300, 0b0100_1000)
        interrupts.write(0xFF0F, 0)
      end

      it 'requests the interrupt, because the wire was low for a moment' do
        stat.catch_up((3 * 456) + 4)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
      end
    end

    # https://gbdev.io/pandocs/Interrupt_Sources.html: the start of VBlank is also a mode 2, and comes first here.
    context 'when VBlank starts, with the sources of modes 1 and 2' do
      before do
        stat.write(150 * 456, 0b0011_0000)
        stat.catch_up(70_224 + (143 * 456))
        interrupts.write(0xFF0F, 0)
      end

      it 'requests the interrupt once', :aggregate_failures do
        stat.catch_up(70_224 + (144 * 456) - 1)
        expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
        interrupts.write(0xFF0F, 0)
        stat.catch_up(70_224 + (144 * 456) + 4)
        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
      end
    end

    # Gambatte's `lcdirq_precedence/m2irq_ly00_lcdstat30` judges it.
    context 'when line 0 starts after VBlank, with the sources of modes 1 and 2' do
      before do
        stat.write(150 * 456, 0b0011_0000)
        interrupts.write(0xFF0F, 0)
      end

      it 'requests nothing, because mode 1 holds until mode 2 does' do
        stat.catch_up(70_224 + 4)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
      end
    end

    # In the line 0 mode 2 lasts only an instant, but it requests its interrupt.
    context 'when line 0 starts, with the source of mode 2' do
      # The write itself may request one, because of the bug of the DMG.
      before do
        stat.write(150 * 456, 0b0010_0000)
        interrupts.write(0xFF0F, 0)
      end

      it 'requests the interrupt' do
        stat.catch_up(70_224 + 4)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
      end
    end

    context 'when two deadlines came' do
      before { stat.write(100, 0b0010_0000) }

      it 'goes past both' do
        stat.catch_up(1000)

        expect(stat.deadline).to eq(3 * 456)
      end
    end

    # A frame of 144 lines, and the start of VBlank, which counts as a mode 2.
    context 'when the source is mode 2, during a whole frame' do
      before { stat.write(150 * 456, 0b0010_0000) }

      it 'has a deadline at the start of each line that is drawn, and one at VBlank' do
        line_starts = (1..143).map { |line| 70_224 + (line * 456) }

        deadlines = Array.new(146) { stat.deadline.tap { |deadline| stat.catch_up(deadline) } }

        expect(deadlines)
          .to eq([70_224 + 1, *line_starts, 70_224 + (144 * 456) - 1, (2 * 70_224) + 1])
      end
    end
  end

  # "It behaves as if $FF were written for one M-cycle": https://gbdev.io/pandocs/STAT.html#spurious-stat-interrupts
  describe '#write' do
    subject(:stat) { described_class.new(timing:, interrupts:) }

    let(:timing) { Ruby::Gbc::Ppu::FrameTiming.new(position: 0, renderer: FixedLineEnds.new(254)) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }

    before { stat.compare_with(0, 7) }

    context 'when some source could make the line high' do
      context 'but the line is high already' do
        before do
          stat.write(100, 0b0000_1000)
          stat.catch_up(255)
          interrupts.write(0xFF0F, 0)
        end

        it 'requests nothing' do
          stat.write(300, 0b0000_1000)

          expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
        end
      end

      context 'and the line is low' do
        it 'requests the interrupt, even if the value selects no source' do
          stat.write(300, 0)

          expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
        end
      end
    end

    context 'when none could, in mode 3' do
      it 'requests nothing' do
        stat.write(100, 0b0111_1000)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
      end
    end

    context 'when the LCD is off' do
      before do
        stat.lcd_stopped(300)
        timing.stop
      end

      it 'requests nothing' do
        stat.write(400, 0b0111_1000)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
      end
    end

    # The bit of LYC stays on, and so does its part of the wire. Gambatte's `lcdoff_lycirqen_1` to `_4` judge it:
    # https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests/lycEnable
    context 'when the LCD was turned off in the line of LYC' do
      before do
        stat.lcd_stopped((7 * 456) + 100)
        timing.stop
      end

      context 'and that source was not selected' do
        it 'requests the interrupt, whatever the value is' do
          stat.write((7 * 456) + 200, 0)

          expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
        end
      end

      context 'and that source was selected already' do
        before do
          stat.write((7 * 456) + 200, 0b0100_0000)
          interrupts.write(0xFF0F, 0)
        end

        it 'requests nothing' do
          stat.write((7 * 456) + 300, 0b0100_0000)

          expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
        end
      end
    end

    # The end of mode 0 blocks the start of mode 2. Gambatte's `ff41_disable_2`, in the same folder, judges it.
    context 'when mode 0 has just ended, and only its source was selected' do
      before do
        stat.write(300, 0b0000_1000)
        interrupts.write(0xFF0F, 0)
      end

      it 'requests nothing' do
        stat.write(456, 0)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
      end
    end
  end

  describe '#compare_with' do
    subject(:stat) { described_class.new(timing:, interrupts:) }

    let(:timing) { Ruby::Gbc::Ppu::FrameTiming.new(position: 0, renderer: FixedLineEnds.new(254)) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }

    before do
      stat.compare_with(0, 7)
      stat.write(100, 0b0100_0000)
    end

    context 'when the line is another' do
      it 'requests nothing' do
        stat.compare_with(100, 3)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
      end
    end

    context 'when it is this line' do
      it 'requests the interrupt' do
        stat.compare_with(100, 0)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
      end
    end

    # https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf, 8.9 and 8.10
    context 'when it is the line 0, and the line 153 has already given way to it' do
      it 'requests the interrupt' do
        stat.compare_with((153 * 456) + 100, 0)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
      end
    end

    # GBMicrotest's `lyc1_write_timing_d` and `line_153_lyc_int_a`: https://github.com/aappleby/GBMicrotest
    context 'when nothing is compared at that moment, because the line is changing' do
      it 'requests nothing for the line that ended', :aggregate_failures do
        stat.compare_with(2 * 456, 1)
        stat.compare_with((153 * 456) + 8, 153)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
      end

      it 'still requests it for the line that starts' do
        stat.compare_with(2 * 456, 2)
        stat.catch_up((2 * 456) + 4)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
      end
    end

    # The interrupt of the line 7 was requested, and the wire is still high when the next line starts.
    context 'when nothing is compared, and the last line was that of LYC' do
      before do
        stat.catch_up((7 * 456) + 4)
        interrupts.write(0xFF0F, 0)
      end

      it 'leaves the wire high, so nothing is requested for the line that starts' do
        stat.compare_with(8 * 456, 8)
        stat.catch_up((8 * 456) + 4)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
      end
    end
  end

  # Mooneye's `stat_lyc_onoff`: https://github.com/Gekkio/mooneye-test-suite/blob/main/acceptance/ppu/stat_lyc_onoff.s
  describe '#lcd_started' do
    subject(:stat) { described_class.new(timing:, interrupts:) }

    let(:timing) { Ruby::Gbc::Ppu::FrameTiming.new(position: 0, renderer: FixedLineEnds.new(254)) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }

    before do
      stat.compare_with(100, 2)
      stat.write(100, 0b0100_0000)
    end

    context 'when the line was high before the LCD went off' do
      before do
        stat.catch_up((2 * 456) + 2)
        stat.lcd_stopped((2 * 456) + 100)
        timing.stop
        interrupts.write(0xFF0F, 0)
        stat.compare_with(2000, 0)
        timing.start(2000)
      end

      it 'requests nothing, because the line stays high' do
        stat.lcd_started(2000)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
      end
    end

    # The bit of STAT is off in that moment, and the wire still holds the last comparison, as in SameBoy, which keeps
    # the two apart. No test ROM is known to judge it.
    context 'when the LCD went off just after the line of LYC' do
      before do
        stat.catch_up((2 * 456) + 2)
        stat.lcd_stopped(3 * 456)
        timing.stop
        interrupts.write(0xFF0F, 0)
        stat.compare_with(2000, 0)
        timing.start(2000)
      end

      it 'requests nothing, because the wire stays high' do
        stat.lcd_started(2000)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
      end
    end

    context 'when the line was low' do
      before do
        stat.lcd_stopped(200)
        timing.stop
        stat.compare_with(2000, 0)
        timing.start(2000)
      end

      it 'requests the interrupt if the line 0 is that of LYC' do
        stat.lcd_started(2000)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
      end
    end
  end
end

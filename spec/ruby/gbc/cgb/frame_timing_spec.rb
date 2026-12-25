# frozen_string_literal: true

# When the CPU sees each thing change on the Color, in dots of a line. No document has them: they come from Gambatte
# (https://github.com/pokemon-speedrunning/gambatte-core/blob/master/libgambatte/src/video.cpp), whose ROMs judge them,
# with AGE's `ly`, `stat-mode`, `oam-read` and `vram-read` (https://github.com/c-sp/age-test-roms). What is not here is
# as on the DMG. In these specs mode 3 ends 256 dots after the start of a line.
RSpec.describe Ruby::Gbc::Cgb::FrameTiming do
  describe '#line' do
    subject(:timing) { described_class.new(position: 0, renderer: FixedLineEnds.new) }

    context 'when the LCD is off' do
      before { timing.stop }

      it { expect(timing.line(1000)).to eq(0) }
    end

    context 'when the LCD is on' do
      # From 1 to 2 no bit stays: the 0 is seen for a dot.
      it 'changes 2 dots before the next line starts, after a dot with only the bits of both' do
        expect([453, 454, 455, 456].map { |dot| timing.line(456 + dot) }).to eq([1, 0, 2, 2])
      end

      it 'is 153 only in the first 4 dots of the last line, and in the last 2 of the one before' do
        expect([-1, 0, 3, 4, 455].map { |dot| timing.line((153 * 456) + dot) }).to eq([153, 153, 153, 0, 0])
      end
    end

    context 'when the LCD is on and the speed is the double' do
      before { timing.speed_changed(double: true) }

      it 'changes a dot later than at the normal speed' do
        expect([454, 455, 456].map { |dot| timing.line(456 + dot) }).to eq([1, 0, 2])
      end

      it 'is 153 for a dot more' do
        expect([0, 4, 5].map { |dot| timing.line((153 * 456) + dot) }).to eq([153, 153, 0])
      end
    end

    context 'when the speed is the normal one again' do
      before do
        timing.speed_changed(double: true)
        timing.speed_changed(double: false)
      end

      it('changes as before') { expect(timing.line(456 + 455)).to eq(2) }
    end
  end

  # The line that is compared with LYC.
  describe '#compared_line' do
    subject(:timing) { described_class.new(position: 0, renderer: FixedLineEnds.new) }

    let(:no_line) { described_class::NO_LINE }

    context 'when the speed is the normal one' do
      it 'is none in the first 2 dots of a line' do
        expect([-1, 0, 1, 2].map { |dot| timing.compared_line((2 * 456) + dot) }).to eq([1, no_line, no_line, 2])
      end

      it('is always there in the line 0') { expect(timing.compared_line(0)).to eq(0) }

      it 'goes from 153 to 0 in the last line, with none for 2 dots' do
        expect([1, 2, 7, 8, 9, 10].map { |dot| timing.compared_line((153 * 456) + dot) })
          .to eq([no_line, 153, 153, no_line, no_line, 0])
      end
    end

    context 'when the speed is the double' do
      before { timing.speed_changed(double: true) }

      it 'is still the line before in the first dot of a line' do
        expect([0, 1, 2].map { |dot| timing.compared_line((2 * 456) + dot) }).to eq([1, no_line, 2])
      end

      it 'is 153 for a dot more' do
        expect([8, 9, 10].map { |dot| timing.compared_line((153 * 456) + dot) }).to eq([153, no_line, 0])
      end
    end
  end

  describe '#mode' do
    subject(:timing) { described_class.new(position: 0, renderer: FixedLineEnds.new) }

    context 'when the LCD is off' do
      before { timing.stop }

      it { expect(timing.mode(456 + 100)).to eq(0) }
    end

    context 'when a line is drawn' do
      it 'goes through the modes 2, 3 and 0, after a dot more of mode 0' do
        expect([0, 1, 80, 81, 255, 256].map { |dot| timing.mode(456 + dot) }).to eq([0, 2, 2, 3, 3, 0])
      end

      it('starts the line 0 like the others') { expect(timing.mode(0)).to eq(0) }
    end

    context 'when a line is drawn at double speed' do
      before { timing.speed_changed(double: true) }

      it 'sees the end of mode 3 a dot later' do
        expect([0, 1, 80, 81, 256, 257].map { |dot| timing.mode(456 + dot) }).to eq([0, 2, 2, 3, 3, 0])
      end

      it('starts the line 0 still in mode 1') { expect([0, 1].map { |dot| timing.mode(dot) }).to eq([1, 2]) }
    end

    context 'when the LCD has just been turned on' do
      before { timing.start(1000) }

      # The line is 4 dots shorter, and has mode 0 in the place of mode 2.
      it('has no mode 2') { expect([0, 79, 80].map { |dot| timing.mode(1000 + dot) }).to eq([0, 0, 3]) }
    end

    context 'when it is VBlank' do
      it 'is 1 from 2 dots after the start of the line 144 on' do
        expect([0, 1, 2, 456].map { |dot| timing.mode((144 * 456) + dot) }).to eq([0, 0, 1, 1])
      end
    end
  end

  describe '#object_memory_readable?' do
    subject(:timing) { described_class.new(position: 0, renderer: FixedLineEnds.new) }

    context 'when the LCD is off' do
      before { timing.stop }

      it { expect(timing).to be_object_memory_readable(456 + 100) }
    end

    context 'when it is VBlank' do
      it { expect(timing).to be_object_memory_readable((144 * 456) + 100) }
    end

    context 'when a line is drawn' do
      it 'is not from the start of the line to the end of mode 3', :aggregate_failures do
        expect(timing).to be_object_memory_readable(455)
        expect(timing).not_to be_object_memory_readable(456)
        expect(timing).not_to be_object_memory_readable(456 + 255)
        expect(timing).to be_object_memory_readable(456 + 256)
      end
    end

    context 'when a line is drawn at double speed' do
      before { timing.speed_changed(double: true) }

      it 'is locked and let go a dot later', :aggregate_failures do
        expect(timing).to be_object_memory_readable(456)
        expect(timing).not_to be_object_memory_readable(456 + 1)
        expect(timing).not_to be_object_memory_readable(456 + 256)
        expect(timing).to be_object_memory_readable(456 + 257)
      end
    end

    # The line has already had 4 dots when the LCD goes on.
    context 'when the LCD has just been turned on' do
      before { timing.start(1000) }

      it 'is until mode 3', :aggregate_failures do
        expect(timing).to be_object_memory_readable(1000 + 76)
        expect(timing).not_to be_object_memory_readable(1000 + 77)
      end
    end

    context 'when the LCD has just been turned on at double speed' do
      before do
        timing.speed_changed(double: true)
        timing.start(1000)
      end

      it 'is for 2 dots more', :aggregate_failures do
        expect(timing).to be_object_memory_readable(1000 + 78)
        expect(timing).not_to be_object_memory_readable(1000 + 79)
      end
    end
  end

  # On the DMG a write still counts in two moments in which a read does not.
  describe '#object_memory_writable?' do
    subject(:timing) { described_class.new(position: 0, renderer: FixedLineEnds.new) }

    context 'when a line is drawn' do
      it 'is not from the start of the line to the end of mode 3', :aggregate_failures do
        expect(timing).to be_object_memory_writable(455)
        expect(timing).not_to be_object_memory_writable(456)
        expect(timing).not_to be_object_memory_writable(456 + 80)
        expect(timing).to be_object_memory_writable(456 + 256)
      end
    end

    context 'when a line is drawn at double speed' do
      before { timing.speed_changed(double: true) }

      it('is locked a dot before the reads') { expect(timing).not_to be_object_memory_writable(456) }
    end

    context 'when the LCD has just been turned on at double speed' do
      before do
        timing.speed_changed(double: true)
        timing.start(1000)
      end

      it 'is locked a dot before the reads', :aggregate_failures do
        expect(timing).to be_object_memory_writable(1000 + 77)
        expect(timing).not_to be_object_memory_writable(1000 + 78)
      end
    end
  end

  # On the DMG it is not in the 4 dots before mode 3.
  describe '#video_memory_readable?' do
    subject(:timing) { described_class.new(position: 0, renderer: FixedLineEnds.new) }

    context 'when the LCD is off' do
      before { timing.stop }

      it { expect(timing).to be_video_memory_readable(456 + 100) }
    end

    context 'when it is VBlank' do
      it { expect(timing).to be_video_memory_readable((144 * 456) + 100) }
    end

    context 'when a line is drawn' do
      it 'is not in mode 3, but for its first 2 dots', :aggregate_failures do
        expect(timing).to be_video_memory_readable(456 + 82)
        expect(timing).not_to be_video_memory_readable(456 + 83)
        expect(timing).not_to be_video_memory_readable(456 + 255)
        expect(timing).to be_video_memory_readable(456 + 256)
      end
    end

    context 'when a line is drawn at double speed' do
      before { timing.speed_changed(double: true) }

      it 'is locked a dot sooner, and let go a dot later', :aggregate_failures do
        expect(timing).to be_video_memory_readable(456 + 81)
        expect(timing).not_to be_video_memory_readable(456 + 82)
        expect(timing).not_to be_video_memory_readable(456 + 256)
        expect(timing).to be_video_memory_readable(456 + 257)
      end
    end

    context 'when the LCD has just been turned on' do
      before { timing.start(1000) }

      it 'is for 2 dots more', :aggregate_failures do
        expect(timing).to be_video_memory_readable(1000 + 80)
        expect(timing).not_to be_video_memory_readable(1000 + 81)
      end
    end

    context 'when the LCD has just been turned on at double speed' do
      before do
        timing.speed_changed(double: true)
        timing.start(1000)
      end

      it 'is for 2 dots more too', :aggregate_failures do
        expect(timing).to be_video_memory_readable(1000 + 79)
        expect(timing).not_to be_video_memory_readable(1000 + 80)
      end
    end
  end

  describe '#video_memory_writable?' do
    subject(:timing) { described_class.new(position: 0, renderer: FixedLineEnds.new) }

    context 'when a line is drawn' do
      it 'is while it can be read', :aggregate_failures do
        expect(timing).to be_video_memory_writable(456 + 82)
        expect(timing).not_to be_video_memory_writable(456 + 83)
      end
    end
  end

  # https://gbdev.io/pandocs/Palettes.html#ff69--bgpd-cgb-mode-only-background-palette-data
  describe '#palettes_accessible?' do
    subject(:timing) { described_class.new(position: 0, renderer: FixedLineEnds.new) }

    context 'when the LCD is off' do
      before { timing.stop }

      it { expect(timing).to be_palettes_accessible(456 + 100) }
    end

    context 'when it is VBlank' do
      it { expect(timing).to be_palettes_accessible((144 * 456) + 100) }
    end

    context 'when a line is drawn' do
      it 'is locked a dot after video RAM, and let go 4 dots after the end of mode 3', :aggregate_failures do
        expect(timing).to be_palettes_accessible(456 + 83)
        expect(timing).not_to be_palettes_accessible(456 + 84)
        expect(timing).not_to be_palettes_accessible(456 + 259)
        expect(timing).to be_palettes_accessible(456 + 260)
      end
    end

    context 'when a line is drawn at double speed' do
      before { timing.speed_changed(double: true) }

      it 'is locked and let go a dot sooner', :aggregate_failures do
        expect(timing).to be_palettes_accessible(456 + 82)
        expect(timing).not_to be_palettes_accessible(456 + 83)
        expect(timing).not_to be_palettes_accessible(456 + 258)
        expect(timing).to be_palettes_accessible(456 + 259)
      end
    end

    context 'when the LCD has just been turned on' do
      before { timing.start(1000) }

      it 'is locked at the same time as video RAM', :aggregate_failures do
        expect(timing).to be_palettes_accessible(1000 + 80)
        expect(timing).not_to be_palettes_accessible(1000 + 81)
      end
    end

    context 'when the LCD has just been turned on at double speed' do
      before do
        timing.speed_changed(double: true)
        timing.start(1000)
      end

      it 'is locked in the same dot as at the normal speed', :aggregate_failures do
        expect(timing).to be_palettes_accessible(1000 + 80)
        expect(timing).not_to be_palettes_accessible(1000 + 81)
      end
    end
  end

  # The DMA to video RAM copies at the end of each line (https://gbdev.io/pandocs/VDMA.html).
  describe '#start' do
    subject(:timing) do
      described_class.new(position: 0, renderer: FixedLineEnds.new).tap { |timing| timing.video_dma = dma }
    end

    let(:dma) { instance_double(Ruby::Gbc::Cgb::VideoDma, lcd_started: nil) }

    it 'tells the DMA that the LCD is on, and when' do
      timing.start(1000)

      expect(dma).to have_received(:lcd_started).with(1000)
    end
  end

  describe '#stop' do
    subject(:timing) do
      described_class.new(position: 0, renderer: FixedLineEnds.new).tap { |timing| timing.video_dma = dma }
    end

    let(:dma) { instance_double(Ruby::Gbc::Cgb::VideoDma, lcd_stopped: nil) }

    it 'tells the DMA that the LCD is off' do
      timing.stop

      expect(dma).to have_received(:lcd_stopped)
    end
  end
end

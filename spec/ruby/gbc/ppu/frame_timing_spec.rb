# frozen_string_literal: true

# What each read of the CPU sees, by its dot in the line. The dots are those of Mooneye's `lcdon_timing-GS` and
# `lcdon_write_timing-GS` (https://github.com/Gekkio/mooneye-test-suite/tree/main/acceptance/ppu), and of TCAGBD, 8.8 to
# 8.11 (https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf).
RSpec.describe Ruby::Gbc::Ppu::FrameTiming do
  describe '#position' do
    subject(:timing) { described_class.new(position: 1000, renderer: FixedLineEnds.new) }

    it('counts from where the frame was at the start of the clock') { expect(timing.position(5)).to eq(1005) }

    it('goes back to 0 at the end of a frame') { expect(timing.position(70_224 - 1000)).to eq(0) }
  end

  describe '#line' do
    subject(:timing) { described_class.new(position: 0, renderer: FixedLineEnds.new) }

    context 'when the LCD is off' do
      before { timing.stop }

      it { expect(timing.line(5000)).to eq(0) }
    end

    context 'when a line is over' do
      it 'is the next one from the first dot on', :aggregate_failures do
        expect(timing.line(455)).to eq(0)
        expect(timing.line(456)).to eq(1)
      end
    end

    # "LY starts reporting $00 only a few dots into it": https://gbdev.io/pandocs/STAT.html#line-153
    context 'when it is the last line' do
      it 'goes back to 0 after 4 dots', :aggregate_failures do
        expect(timing.line((153 * 456) + 3)).to eq(153)
        expect(timing.line((153 * 456) + 4)).to eq(0)
      end
    end

    context 'when the frame is over' do
      it('starts again') { expect(timing.line(70_224 + 456)).to eq(1) }
    end

    context 'when it is asked many times' do
      it('creates no object') { expect { timing.line(500) }.to allocate_nothing }
    end
  end

  describe '#compared_line' do
    subject(:timing) { described_class.new(position: 0, renderer: FixedLineEnds.new) }

    context 'when a line starts' do
      it 'is none for 4 dots', :aggregate_failures do
        expect(timing.compared_line(456)).to eq(described_class::NO_LINE)
        expect(timing.compared_line(460)).to eq(1)
      end
    end

    context 'when a frame starts' do
      it('is already 0') { expect(timing.compared_line(70_224)).to eq(0) }
    end

    context 'when it is the last line' do
      it 'is 153 for 4 dots only, between two times with none', :aggregate_failures do
        expect(timing.compared_line((153 * 456) + 3)).to eq(described_class::NO_LINE)
        expect(timing.compared_line((153 * 456) + 4)).to eq(153)
        expect(timing.compared_line((153 * 456) + 8)).to eq(described_class::NO_LINE)
        expect(timing.compared_line((153 * 456) + 12)).to eq(0)
      end
    end
  end

  describe '#mode' do
    subject(:timing) { described_class.new(position: 0, renderer: FixedLineEnds.new) }

    context 'when the LCD is off' do
      before { timing.stop }

      it { expect(timing.mode(5000)).to eq(0) }
    end

    context 'when a line is drawn' do
      it 'is 0 for 4 dots, 2 for 80, 3 until the line is drawn, and 0 to the end', :aggregate_failures do
        expect(timing.mode(456)).to eq(0)
        expect(timing.mode(456 + 4)).to eq(2)
        expect(timing.mode(456 + 83)).to eq(2)
        expect(timing.mode(456 + 84)).to eq(3)
        expect(timing.mode(456 + 255)).to eq(3)
        expect(timing.mode(456 + 256)).to eq(0)
        expect(timing.mode(456 + 455)).to eq(0)
      end
    end

    context 'when VBlank starts' do
      it 'is 1 after 4 dots, and to the end of the frame', :aggregate_failures do
        expect(timing.mode((144 * 456) + 3)).to eq(0)
        expect(timing.mode((144 * 456) + 4)).to eq(1)
        expect(timing.mode((145 * 456) + 100)).to eq(1)
        expect(timing.mode(70_223)).to eq(1)
        expect(timing.mode(70_224)).to eq(0)
      end
    end

    # "line 0 starts with mode 0 and goes straight to mode 3": `lcdon_timing-GS`.
    context 'when the LCD has just been turned on' do
      before { timing.start(1000) }

      it 'has no mode 2 in the first line, which is 4 dots shorter', :aggregate_failures do
        expect(timing.mode(1000 + 79)).to eq(0)
        expect(timing.mode(1000 + 80)).to eq(3)
        expect(timing.mode(1000 + 252)).to eq(0)
        expect(timing.line(1000 + 452)).to eq(1)
        expect(timing.mode(1000 + 456)).to eq(2)
      end

      it('has it in the first line of the next frame') { expect(timing.mode(1000 + 70_224)).to eq(2) }
    end
  end

  # Asking the renderer makes it draw, and games ask for the mode in tight loops.
  describe '#hblank_requested?' do
    context 'when the line cannot be over yet' do
      subject(:timing) { described_class.new(position: 0, renderer:) }

      let(:renderer) { instance_double(Ruby::Gbc::Ppu::Renderer, line_drawn?: true) }

      it 'is false, and the renderer is not asked', :aggregate_failures do
        expect(timing).not_to be_hblank_requested(456 + 253, 253)
        expect(renderer).not_to have_received(:line_drawn?)
      end
    end

    # SameBoy (GB_display_run, https://github.com/LIJI32/SameBoy/blob/master/Core/display.c), and GBMicrotest's
    # `hblank_int_*`.
    context 'when the line may be over' do
      subject(:timing) { described_class.new(position: 0, renderer: FixedLineEnds.new(260)) }

      it 'is true one dot after the line is drawn', :aggregate_failures do
        expect(timing).not_to be_hblank_requested(456 + 260, 260)
        expect(timing).to be_hblank_requested(456 + 261, 261)
      end
    end
  end

  describe '#next_hblank_request' do
    subject(:timing) { described_class.new(position: 0, renderer: FixedLineEnds.new(260)) }

    it 'is the first dot in which a line can end, before it is near', :aggregate_failures do
      expect(timing.next_hblank_request(456 + 100)).to eq(456 + 254)
      expect(timing.next_hblank_request((143 * 456) + 300)).to eq(70_224 + 254)
      expect(timing.next_hblank_request((150 * 456) + 100)).to eq(70_224 + 254)
    end

    it 'is what the renderer says near the end, and never in the past', :aggregate_failures do
      expect(timing.next_hblank_request(456 + 254)).to eq(456 + 261)
      expect(timing.next_hblank_request(456 + 260)).to eq(456 + 261)
    end

    it('is in the next line after that') { expect(timing.next_hblank_request(456 + 261)).to eq((2 * 456) + 254) }
  end

  # The PPU reads VRAM in mode 3, and OAM in modes 2 and 3: https://gbdev.io/pandocs/Accessing_VRAM_and_OAM.html
  describe '#object_memory_readable?' do
    subject(:timing) { described_class.new(position: 0, renderer: FixedLineEnds.new) }

    context 'when a line is drawn' do
      it 'is not from the start of the line to the end of mode 3', :aggregate_failures do
        expect(timing).to be_object_memory_readable(455)
        expect(timing).not_to be_object_memory_readable(456)
        expect(timing).not_to be_object_memory_readable(456 + 255)
        expect(timing).to be_object_memory_readable(456 + 256)
      end
    end

    context 'when it is VBlank' do
      it { expect(timing).to be_object_memory_readable(144 * 456) }
    end

    context 'when the LCD has just been turned on' do
      before { timing.start(1000) }

      it 'is until mode 3', :aggregate_failures do
        expect(timing).to be_object_memory_readable(1000 + 79)
        expect(timing).not_to be_object_memory_readable(1000 + 80)
      end
    end

    context 'when the LCD is off' do
      before { timing.stop }

      it { expect(timing).to be_object_memory_readable(456) }
    end
  end

  describe '#object_memory_writable?' do
    subject(:timing) { described_class.new(position: 0, renderer: FixedLineEnds.new) }

    context 'when a line is drawn' do
      it 'is in the first 4 dots, and in 4 more between modes 2 and 3', :aggregate_failures do
        expect(timing).to be_object_memory_writable(456 + 3)
        expect(timing).not_to be_object_memory_writable(456 + 4)
        expect(timing).not_to be_object_memory_writable(456 + 79)
        expect(timing).to be_object_memory_writable(456 + 80)
        expect(timing).not_to be_object_memory_writable(456 + 84)
        expect(timing).to be_object_memory_writable(456 + 256)
      end
    end

    context 'when it is VBlank' do
      it { expect(timing).to be_object_memory_writable((144 * 456) + 4) }
    end

    context 'when the LCD has just been turned on' do
      before { timing.start(1000) }

      it('is until mode 3') { expect(timing).to be_object_memory_writable(1000 + 10) }
    end

    context 'when the LCD is off' do
      before { timing.stop }

      it { expect(timing).to be_object_memory_writable(456 + 4) }
    end
  end

  describe '#video_memory_readable?' do
    subject(:timing) { described_class.new(position: 0, renderer: FixedLineEnds.new) }

    context 'when a line is drawn' do
      it 'is not from 4 dots before mode 3 to its end', :aggregate_failures do
        expect(timing).to be_video_memory_readable(456 + 79)
        expect(timing).not_to be_video_memory_readable(456 + 80)
        expect(timing).not_to be_video_memory_readable(456 + 255)
        expect(timing).to be_video_memory_readable(456 + 256)
      end
    end

    context 'when it is VBlank' do
      it { expect(timing).to be_video_memory_readable((144 * 456) + 100) }
    end

    context 'when the LCD has just been turned on' do
      before { timing.start(1000) }

      it 'is until mode 3', :aggregate_failures do
        expect(timing).to be_video_memory_readable(1000 + 79)
        expect(timing).not_to be_video_memory_readable(1000 + 80)
      end
    end

    context 'when the LCD is off' do
      before { timing.stop }

      it { expect(timing).to be_video_memory_readable(456 + 100) }
    end
  end

  describe '#video_memory_writable?' do
    subject(:timing) { described_class.new(position: 0, renderer: FixedLineEnds.new) }

    context 'when a line is drawn' do
      it 'is not in mode 3', :aggregate_failures do
        expect(timing).to be_video_memory_writable(456 + 83)
        expect(timing).not_to be_video_memory_writable(456 + 84)
        expect(timing).not_to be_video_memory_writable(456 + 255)
        expect(timing).to be_video_memory_writable(456 + 256)
      end
    end

    context 'when the LCD is off' do
      before { timing.stop }

      it { expect(timing).to be_video_memory_writable(456 + 100) }
    end
  end

  describe '#next_dot_at' do
    subject(:timing) { described_class.new(position: 100, renderer: FixedLineEnds.new) }

    context 'when the position is still to come in this frame' do
      it { expect(timing.next_dot_at(456, after: 0)).to eq(356) }
    end

    context 'when the position has passed' do
      it('is in the next frame') { expect(timing.next_dot_at(50, after: 0)).to eq(70_224 - 50) }
    end

    context 'when the frame is there now' do
      it('is a frame later') { expect(timing.next_dot_at(100, after: 0)).to eq(70_224) }
    end
  end
end

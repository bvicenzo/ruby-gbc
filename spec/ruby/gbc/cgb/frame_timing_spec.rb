# frozen_string_literal: true

# When the CPU reaches the memories of the picture on the Color. What is not here is as on the DMG. Gambatte's
# `vram_m3`, `oam_access`, `cgbpal_m3` and `enable_display` judge the dots
# (https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests).
RSpec.describe Ruby::Gbc::Cgb::FrameTiming do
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
      it 'is not in mode 3', :aggregate_failures do
        expect(timing).to be_video_memory_readable(456 + 83)
        expect(timing).not_to be_video_memory_readable(456 + 84)
        expect(timing).not_to be_video_memory_readable(456 + 255)
        expect(timing).to be_video_memory_readable(456 + 256)
      end
    end

    context 'when the LCD has just been turned on' do
      before { timing.start(1000) }

      it 'is until 4 dots after mode 3 starts', :aggregate_failures do
        expect(timing).to be_video_memory_readable(1000 + 83)
        expect(timing).not_to be_video_memory_readable(1000 + 84)
      end
    end
  end

  describe '#video_memory_writable?' do
    subject(:timing) { described_class.new(position: 0, renderer: FixedLineEnds.new) }

    context 'when the LCD has just been turned on' do
      before { timing.start(1000) }

      it 'is while it can be read', :aggregate_failures do
        expect(timing).to be_video_memory_writable(1000 + 83)
        expect(timing).not_to be_video_memory_writable(1000 + 84)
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
  end

  # https://gbdev.io/pandocs/Palettes.html#ff69--bcpdbgpd-cgb-mode-only-background-color-palette-data--background-palette-data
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
      it 'is not from the start of mode 3 to 4 dots after its end', :aggregate_failures do
        expect(timing).to be_palettes_accessible(456 + 83)
        expect(timing).not_to be_palettes_accessible(456 + 84)
        expect(timing).not_to be_palettes_accessible(456 + 259)
        expect(timing).to be_palettes_accessible(456 + 260)
      end
    end

    context 'when the LCD has just been turned on' do
      before { timing.start(1000) }

      it 'is until 4 dots after mode 3 starts', :aggregate_failures do
        expect(timing).to be_palettes_accessible(1000 + 83)
        expect(timing).not_to be_palettes_accessible(1000 + 84)
      end
    end
  end
end

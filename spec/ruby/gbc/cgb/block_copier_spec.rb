# frozen_string_literal: true

# https://gbdev.io/pandocs/VDMA.html#source-and-destination
RSpec.describe Ruby::Gbc::Cgb::BlockCopier do
  describe '#write' do
    subject(:copier) { described_class.new(bus:, video_memory:, oam_dma:) }

    let(:bus) do
      ScreenlessBus.with({}, rom: { 0x4120 => [*1..16], 0x4130 => [*17..32] }, model: Ruby::Gbc::Cgb)
    end
    let(:video_memory) { instance_double(Ruby::Gbc::Ppu::VideoMemory, write: nil) }
    let(:oam_dma) { instance_double(Ruby::Gbc::Cgb::OamDma, video_dma_copied: nil) }

    context 'when the addresses have bits that the DMA ignores' do
      before do
        copier.write(0xFF51, 0x41)
        copier.write(0xFF52, 0x2F)
        copier.write(0xFF53, 0xE8)
        copier.write(0xFF54, 0x5F)
        copier.copy_block
      end

      it 'takes the low 4 bits of both as 0, and only 13 bits of the destination', :aggregate_failures do
        expect(video_memory).to have_received(:write).exactly(16).times
        expect(video_memory).to have_received(:write).with(0x8850, 1)
        expect(video_memory).to have_received(:write).with(0x885F, 16)
      end
    end

    context 'when only a half of an address changes after a copy' do
      before do
        copier.write(0xFF51, 0x41)
        copier.write(0xFF52, 0x20)
        copier.write(0xFF53, 0x00)
        copier.write(0xFF54, 0x00)
        copier.copy_block
        copier.write(0xFF54, 0x80)
        copier.copy_block
      end

      # SameSuite's `dma/gbc_dma_cont`.
      it 'goes on from where the other half was', :aggregate_failures do
        expect(video_memory).to have_received(:write).with(0x8080, 17)
        expect(video_memory).to have_received(:write).with(0x808F, 32)
      end
    end
  end

  describe '#copy_block' do
    subject(:copier) { described_class.new(bus:, video_memory:, oam_dma:) }

    let(:video_memory) { instance_double(Ruby::Gbc::Ppu::VideoMemory, write: nil) }
    let(:oam_dma) { instance_double(Ruby::Gbc::Cgb::OamDma, video_dma_copied: nil) }

    # "Each 16-byte copy takes 8 µs": https://gbdev.io/pandocs/VDMA.html#transfer-timings. A dot is 1 / 4 194 304 s.
    context 'when the source is ROM' do
      let(:bus) { ScreenlessBus.with({}, rom: { 0x4000 => [*1..16] }, model: Ruby::Gbc::Cgb) }

      before { copier.write(0xFF51, 0x40) }

      it('takes 32 dots') { expect { copier.copy_block }.to change(bus, :elapsed_dots).by(32) }

      it 'shows each byte to an OAM DMA, with its address', :aggregate_failures do
        copier.copy_block

        expect(oam_dma).to have_received(:video_dma_copied).exactly(16).times
        expect(oam_dma).to have_received(:video_dma_copied).with(0x400F, 16)
      end
    end

    context 'when the source is ROM at double speed' do
      let(:bus) { ScreenlessBus.with({}, model: Ruby::Gbc::Cgb) }

      before { bus.speed_changed(double: true) }

      it('takes 32 dots too') { expect { copier.copy_block }.to change(bus, :elapsed_dots).by(32) }
    end

    context 'when the source is work RAM' do
      let(:bus) { ScreenlessBus.with({ 0xDFF0 => [*1..16] }, model: Ruby::Gbc::Cgb) }

      before do
        copier.write(0xFF51, 0xDF)
        copier.write(0xFF52, 0xF0)
        copier.copy_block
      end

      it('copies it') { expect(video_memory).to have_received(:write).with(0x800F, 16) }
    end

    # "Trying to specify a source address in VRAM will cause garbage to be copied". Gambatte's `dma/dma_vram_read` says
    # which, and `dma/dma_oam_read` and `dma/dma_hiram_read` what comes from the addresses from $E000 on.
    context 'when the source is video RAM' do
      let(:bus) { ScreenlessBus.with({ 0x8000 => [0x12] * 16 }, model: Ruby::Gbc::Cgb) }

      before do
        copier.write(0xFF51, 0x80)
        copier.copy_block
      end

      it('copies $FF') { expect(video_memory).to have_received(:write).with(anything, 0xFF).exactly(16).times }
    end

    context 'when the source is past work RAM' do
      let(:bus) { ScreenlessBus.with({ 0xC000 => [0x12] * 16 }, model: Ruby::Gbc::Cgb) }

      before do
        copier.write(0xFF51, 0xE0)
        copier.copy_block
      end

      it('copies $FF') { expect(video_memory).to have_received(:write).with(anything, 0xFF).exactly(16).times }
    end

    context 'when the source gets to the end of the addresses' do
      let(:bus) { ScreenlessBus.with({}, rom: { 0x0000 => [0x77] }, model: Ruby::Gbc::Cgb) }

      before do
        copier.write(0xFF51, 0xFF)
        copier.write(0xFF52, 0xF0)
        2.times { copier.copy_block }
      end

      it('goes on from $0000') { expect(video_memory).to have_received(:write).with(0x8010, 0x77) }
    end
  end

  describe '#copy_block_at_once' do
    subject(:copier) { described_class.new(bus:, video_memory:, oam_dma:) }

    let(:bus) { ScreenlessBus.with({}, rom: { 0x0000 => [*1..16] }, model: Ruby::Gbc::Cgb) }
    let(:video_memory) { instance_double(Ruby::Gbc::Ppu::VideoMemory, write: nil) }
    let(:oam_dma) { instance_double(Ruby::Gbc::Cgb::OamDma, video_dma_copied: nil) }

    it 'copies the 16 bytes, with no time passing', :aggregate_failures do
      expect { copier.copy_block_at_once }.not_to change(bus, :elapsed_dots)
      expect(video_memory).to have_received(:write).exactly(16).times
      expect(video_memory).to have_received(:write).with(0x800F, 16)
    end
  end

  # "They keep counting up, and the transfer aborts if they overflow".
  describe '#past_the_end?' do
    subject(:copier) { described_class.new(bus:, video_memory:, oam_dma:) }

    let(:bus) { ScreenlessBus.with({}, model: Ruby::Gbc::Cgb) }
    let(:video_memory) { instance_double(Ruby::Gbc::Ppu::VideoMemory, write: nil) }
    let(:oam_dma) { instance_double(Ruby::Gbc::Cgb::OamDma, video_dma_copied: nil) }

    context 'when the destination went past $FFFF' do
      before do
        copier.write(0xFF53, 0xFF)
        copier.write(0xFF54, 0xF0)
        copier.copy_block
      end

      it { expect(copier).to be_past_the_end }
    end

    context 'when the destination went past the end of video RAM' do
      before do
        copier.write(0xFF53, 0x9F)
        copier.write(0xFF54, 0xF0)
        copier.copy_block
      end

      it { expect(copier).not_to be_past_the_end }
    end
  end
end

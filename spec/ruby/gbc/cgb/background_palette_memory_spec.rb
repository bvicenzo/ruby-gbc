# frozen_string_literal: true

# What it shares with the memory of the objects is in the specs of that one.
RSpec.describe Ruby::Gbc::Cgb::BackgroundPaletteMemory do
  describe '#write' do
    subject(:palettes) { described_class.new(clock:, timing:, renderer:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 1000) }
    let(:timing) { instance_double(Ruby::Gbc::Cgb::FrameTiming, palettes_accessible?: true) }
    let(:renderer) { instance_double(Ruby::Gbc::Cgb::Renderer, change_background_colour: nil) }

    # The boot ROM leaves every colour white, so the other byte of this one is $FF
    # (https://gbdev.io/pandocs/Palettes.html#lcd-color-palettes-cgb-only).
    it 'tells the renderer the colour of the background: the dot, its place, and its 15 bits' do
      palettes.write(0xFF68, 6)
      palettes.write(0xFF69, 0x34)

      expect(renderer).to have_received(:change_background_colour).with(1000, 3, 0x7F34)
    end
  end
end

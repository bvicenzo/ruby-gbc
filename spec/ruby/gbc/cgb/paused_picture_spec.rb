# frozen_string_literal: true

# https://gbdev.io/pandocs/CGB_Registers.html#ff4d--spd-cgb-mode-only-prepare-speed-switch: what the PPU reaches in the
# pause depends on the mode in which it starts. Mode 3 ends 256 dots after the start of a line.
RSpec.describe Ruby::Gbc::Cgb::PausedPicture do
  describe '#pause' do
    subject(:picture) { described_class.new(timing:, renderer:) }

    let(:timing) { Ruby::Gbc::Cgb::FrameTiming.new(position: 0, renderer: FixedLineEnds.new) }
    let(:renderer) do
      instance_double(
        Ruby::Gbc::Cgb::Renderer,
        hide_colours: nil,
        hide_objects_in_pause: nil,
        catch_up_with_search: nil
      )
    end

    context 'when it is mode 3' do
      it 'hides nothing', :aggregate_failures do
        picture.pause(456 + 100, 70_000)

        expect(renderer).not_to have_received(:hide_colours)
        expect(renderer).not_to have_received(:hide_objects_in_pause)
      end
    end

    context 'when it is mode 2' do
      it 'hides the objects until the end of the pause', :aggregate_failures do
        picture.pause(456 + 40, 70_000)

        expect(renderer).to have_received(:catch_up_with_search).with(456 + 40).ordered
        expect(renderer).to have_received(:hide_objects_in_pause).with(456 + 40, 70_000).ordered
        expect(renderer).not_to have_received(:hide_colours)
      end
    end

    context 'when it is mode 1' do
      it 'hides the colours' do
        picture.pause(150 * 456, 140_000)

        expect(renderer).to have_received(:hide_colours).with(150 * 456)
      end
    end

    context 'when it is mode 0' do
      it 'hides the colours' do
        picture.pause(456 + 300, 70_000)

        expect(renderer).to have_received(:hide_colours).with(456 + 300)
      end
    end
  end

  describe '#go_on' do
    subject(:picture) { described_class.new(timing:, renderer:) }

    let(:timing) { Ruby::Gbc::Cgb::FrameTiming.new(position: 0, renderer: FixedLineEnds.new) }
    let(:renderer) do
      instance_double(
        Ruby::Gbc::Cgb::Renderer,
        hide_colours: nil,
        show_colours: nil,
        hide_objects_in_pause: nil,
        catch_up_with_search: nil
      )
    end

    context 'when the pause started in mode 3' do
      before { picture.pause(456 + 100, 70_000) }

      it 'has nothing to give back', :aggregate_failures do
        picture.go_on(5000)

        expect(renderer).not_to have_received(:show_colours)
        expect(renderer).not_to have_received(:hide_objects_in_pause)
      end
    end

    context 'when the pause started in mode 2' do
      before { picture.pause(456 + 40, 70_000) }

      it 'hides no object from then on' do
        picture.go_on(5000)

        expect(renderer).to have_received(:hide_objects_in_pause).with(456 + 40, 5000)
      end
    end

    context 'when the pause started in mode 1' do
      before { picture.pause(150 * 456, 140_000) }

      it 'gives the colours back' do
        picture.go_on(80_000)

        expect(renderer).to have_received(:show_colours).with(80_000)
      end
    end

    context 'when the pause started in mode 0' do
      before { picture.pause(456 + 300, 70_000) }

      it 'gives the colours back' do
        picture.go_on(5000)

        expect(renderer).to have_received(:show_colours).with(5000)
      end
    end
  end
end

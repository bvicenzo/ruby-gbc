# frozen_string_literal: true

# What differs from the DMG, in both modes of the Color. The window is in a line if LCDC has it on and the frame reached
# the line of WY.
RSpec.describe Ruby::Gbc::Cgb::WindowPosition do
  describe '#start_column' do
    subject(:window) { described_class.new(window_x:, window_y: 0, control: 0b0010_0000) }

    before { window.reach_line(0) }

    # On the DMG it waits for the next line. Gambatte's `window/on_screen/wx*_wxA6*` judge it.
    context 'when WX is 166' do
      let(:window_x) { 166 }

      it('is the last of the screen') { expect(window.start_column).to eq(159) }
    end

    context 'when WX is 167' do
      let(:window_x) { 167 }

      it('is nowhere') { expect(window.start_column).to eq(described_class::NOWHERE) }
    end

    context 'when the window is off' do
      let(:window_x) { 7 }

      it 'is nowhere' do
        window.control = 0

        expect(window.start_column).to eq(described_class::NOWHERE)
      end
    end
  end

  describe '#start_drawing' do
    subject(:window) { described_class.new(window_x: 166, window_y: 0, control: 0b0010_0000) }

    before { window.reach_line(0) }

    it 'never says that a window waited for this line' do
      window.finish_line(false)

      expect(window.start_drawing).to be(false)
    end
  end

  # Mealybug's `m3_wx_4_change` and `m3_wx_5_change` have no picture for the Color, but the others have no such pixel.
  describe '#late_at?' do
    subject(:window) { described_class.new(window_x: 7 + 20, window_y: 0, control: 0b0010_0000) }

    before { window.reach_line(0) }

    it('is false one column after the window') { expect(window).not_to be_late_at(21) }
  end

  describe '#first_column_at?' do
    context 'when WX is not 0' do
      subject(:window) { described_class.new(window_x: 7 + 20) }

      it('is false even in its column') { expect(window).not_to be_first_column_at(20) }
    end

    context 'when WX is 0' do
      subject(:window) { described_class.new(window_x: 0) }

      it 'is true in its column only', :aggregate_failures do
        expect(window).to be_first_column_at(-7)
        expect(window).not_to be_first_column_at(-6)
      end
    end
  end

  describe '#gap_at?' do
    subject(:window) { described_class.new(window_x: 7 + 20, window_y: 0, control: 0b0010_0000) }

    before { window.reach_line(0) }

    it 'is false when the window goes off, even in its column' do
      window.control = 0

      expect(window).not_to be_gap_at(20)
    end
  end
end

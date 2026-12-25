# frozen_string_literal: true

# https://gbdev.io/pandocs/Window.html. In LCDC the window is the bit 5. WX has the column of the screen plus 7.
RSpec.describe Ruby::Gbc::Ppu::WindowPosition do
  describe '#start_column' do
    context 'when the frame did not reach the line of WY' do
      subject(:window) { described_class.new(window_x: 7 + 20, window_y: 10, control: 0b0010_0000) }

      it 'is nowhere' do
        window.reach_line(9)

        expect(window.start_column).to eq(described_class::NOWHERE)
      end

      # Mealybug's `m2_win_en_toggle` needs this one and the next: https://github.com/mattcurrie/mealybug-tearoom-tests
      it 'is the column of WX once the line is written to WY, and compared again', :aggregate_failures do
        window.reach_line(9)

        expect { window.window_y = 9 }.not_to change(window, :start_column)
        expect { window.compare_line }.to change(window, :start_column).to(20)
      end
    end

    context 'when the frame reached the line of WY with the window off' do
      subject(:window) { described_class.new(window_x: 7 + 20, window_y: 10, control: 0) }

      before { window.reach_line(10) }

      it('is nowhere') { expect(window.start_column).to eq(described_class::NOWHERE) }

      it 'is the column of WX if the window goes on in that line, once it is compared again', :aggregate_failures do
        expect { window.control = 0b0010_0000 }.not_to change(window, :start_column)
        expect { window.compare_line }.to change(window, :start_column).to(20)
      end

      it 'is nowhere if the window goes on in a line after it' do
        window.reach_line(11)
        window.control = 0b0010_0000
        window.compare_line

        expect(window.start_column).to eq(described_class::NOWHERE)
      end
    end

    context 'when the frame reached the line of WY with the window on' do
      subject(:window) { described_class.new(window_x: 7 + 20, window_y: 10, control: 0b0010_0000) }

      before { window.reach_line(10) }

      it('is the column of WX') { expect(window.start_column).to eq(20) }

      it 'is the same in the lines after it, whatever WY says then' do
        window.reach_line(11)
        window.window_y = 100

        expect(window.start_column).to eq(20)
      end

      it 'is nowhere while the window is off, and there again when it goes on', :aggregate_failures do
        window.reach_line(12)

        expect { window.control = 0 }.to change(window, :start_column).from(20).to(described_class::NOWHERE)
        expect { window.control = 0b0010_0000 }.to change(window, :start_column).to(20)
      end

      it 'is nowhere in the next frame, until that line' do
        window.reach_line(0)

        expect(window.start_column).to eq(described_class::NOWHERE)
      end

      it 'is before the first column with a WX under 7' do
        window.window_x = 0

        expect(window.start_column).to eq(-7)
      end

      it 'is the last but one column with a WX of 165' do
        window.window_x = 165

        expect(window.start_column).to eq(158)
      end

      # Gambatte's `window/on_screen/wxA6_*` judge this one:
      # https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests/window/on_screen
      it 'is nowhere with a WX of 166' do
        window.window_x = 166

        expect(window.start_column).to eq(described_class::NOWHERE)
      end
    end
  end

  # The three rules of plans/14-mode-3-timing.md, "Three more rules of the window". The window starts in the column 20.
  describe '#late_at?' do
    context 'when the frame reached the window' do
      subject(:window) { described_class.new(window_x: 7 + 20, window_y: 0, control: 0b0010_0000) }

      before { window.reach_line(0) }

      it('is true one column after its first, and only there') do
        expect([19, 20, 21, 22].map { |position| window.late_at?(position) }).to eq([false, false, true, false])
      end
    end

    context 'when WX is 0' do
      subject(:window) { described_class.new(window_x: 0, window_y: 0, control: 0b0010_0000) }

      before { window.reach_line(0) }

      it('is never true') { expect(window).not_to be_late_at(-6) }
    end

    context 'when the frame did not reach the window' do
      subject(:window) { described_class.new(window_x: 7 + 20, window_y: 100, control: 0b0010_0000) }

      before { window.reach_line(0) }

      it('is false') { expect(window).not_to be_late_at(21) }
    end
  end

  describe '#first_column_at?' do
    subject(:window) { described_class.new(window_x: 7 + 20) }

    it 'is true in the column of WX, even with the window off', :aggregate_failures do
      expect(window).to be_first_column_at(20)
      expect(window).not_to be_first_column_at(21)
    end
  end

  describe '#gap_at?' do
    context 'when the frame reached the window, and then it went off' do
      subject(:window) { described_class.new(window_x: 7 + 20, window_y: 0, control: 0b0010_0000) }

      before { window.reach_line(0) }

      it 'is true only in the column where it would start', :aggregate_failures do
        window.control = 0

        expect(window).to be_gap_at(20)
        expect(window).not_to be_gap_at(21)
      end
    end

    context 'when the window is on' do
      subject(:window) { described_class.new(window_x: 7 + 20, window_y: 0, control: 0b0010_0000) }

      before { window.reach_line(0) }

      it('is false') { expect(window).not_to be_gap_at(20) }
    end

    context 'when the frame did not reach the window' do
      subject(:window) { described_class.new(window_x: 7 + 20, window_y: 0, control: 0) }

      before { window.reach_line(0) }

      it('is false') { expect(window).not_to be_gap_at(20) }
    end

    context 'when WX is 0' do
      subject(:window) { described_class.new(window_x: 0, window_y: 0, control: 0b0010_0000) }

      before { window.reach_line(0) }

      it 'is also true before the first position that exists', :aggregate_failures do
        window.control = 0

        expect(window).to be_gap_at(-7)
        expect(window).to be_gap_at(-8)
        expect(window).not_to be_gap_at(0)
      end
    end
  end

  # A run of whole tiles can go until 8 pixels reach the column before the 20, where the window starts.
  describe '#last_position_before' do
    context 'when the frame reached the window' do
      subject(:window) { described_class.new(window_x: 7 + 20, window_y: 0, control: 0b0010_0000) }

      before { window.reach_line(0) }

      it 'is 9 before the start of the window, up to one column after it', :aggregate_failures do
        expect(window.last_position_before(0)).to eq(11)
        expect(window.last_position_before(21)).to eq(11)
      end

      it('has no limit after that') { expect(window.last_position_before(22)).to eq(described_class::NOWHERE) }
    end

    context 'when the frame did not reach the window' do
      subject(:window) { described_class.new(window_x: 7 + 20, window_y: 100, control: 0b0010_0000) }

      before { window.reach_line(0) }

      it('has no limit') { expect(window.last_position_before(0)).to eq(described_class::NOWHERE) }
    end
  end

  # The pixels before the column 0 are not seen, and can be dropped together if the window does nothing with them.
  describe '#nothing_before_screen?' do
    context 'when the frame did not reach the window' do
      subject(:window) { described_class.new(window_x: 0, window_y: 100, control: 0b0010_0000) }

      before { window.reach_line(0) }

      it { expect(window).to be_nothing_before_screen }
    end

    context 'when the frame reached the window' do
      subject(:window) { described_class.new(window_y: 0, control: 0b0010_0000) }

      before { window.reach_line(0) }

      it 'is false while the window starts before the screen', :aggregate_failures do
        window.window_x = 6
        expect(window).not_to be_nothing_before_screen

        window.window_x = 7
        expect(window).to be_nothing_before_screen
      end

      # What a window that is off leaves is a gap, a dot before it would start.
      it 'needs one column more when the window goes off', :aggregate_failures do
        window.window_x = 7
        window.control = 0
        expect(window).not_to be_nothing_before_screen

        window.window_x = 8
        expect(window).to be_nothing_before_screen
      end
    end
  end

  describe '#next_row' do
    subject(:window) { described_class.new(window_x: 7, window_y: 0, control: 0b0010_0000) }

    before { window.reach_line(0) }

    it('counts the rows from 0 on') { expect([window.next_row, window.next_row, window.next_row]).to eq([0, 1, 2]) }

    it 'goes on in the same line' do
      window.next_row
      window.reach_line(0)

      expect(window.next_row).to eq(1)
    end

    it 'counts from 0 again in the next frame' do
      3.times { window.next_row }
      window.reach_line(1)
      window.reach_line(0)

      expect(window.next_row).to eq(0)
    end

    it 'goes on from the same row after a line that did not have the window' do
      window.next_row
      window.finish_line(false)

      expect(window.next_row).to eq(1)
    end

    # With a WX of 166, two rows can go in each line.
    it 'goes back to 0 after 255' do
      256.times { window.next_row }

      expect(window.next_row).to eq(0)
    end
  end

  # Gambatte's `window/on_screen/wxA6_*` judge all of it (plan 12, decision 2).
  describe '#start_drawing' do
    context 'when no line ended with a WX of 166' do
      subject(:window) { described_class.new(window_x: 165, window_y: 0, control: 0b0010_0000) }

      before do
        window.reach_line(0)
        window.finish_line(true)
      end

      it('has no window from the start') { expect(window.start_drawing).to be(false) }
    end

    context 'when a line ended with a WX of 167' do
      subject(:window) { described_class.new(window_x: 167, window_y: 0, control: 0b0010_0000) }

      before do
        window.reach_line(0)
        window.finish_line(false)
      end

      it('has no window from the start') { expect(window.start_drawing).to be(false) }
    end

    context 'when a line ended with a WX of 166 before the line of WY' do
      subject(:window) { described_class.new(window_x: 166, window_y: 1, control: 0b0010_0000) }

      before do
        window.reach_line(0)
        window.finish_line(false)
      end

      it('has no window from the start') { expect(window.start_drawing).to be(false) }
    end

    context 'when a line ended with a WX of 166 and had no window' do
      subject(:window) { described_class.new(window_x: 166, window_y: 0, control: 0b0010_0000) }

      before do
        window.reach_line(0)
        window.finish_line(false)
      end

      it 'has the window from the start, and in its second row', :aggregate_failures do
        expect(window.start_drawing).to be(true)
        expect(window.next_row).to eq(1)
      end

      it 'has it only once' do
        window.start_drawing

        expect(window.start_drawing).to be(false)
      end
    end

    context 'when a line ended with a WX of 166 and had the window' do
      subject(:window) { described_class.new(window_x: 166, window_y: 0, control: 0b0010_0000) }

      before do
        window.reach_line(0)
        window.finish_line(true)
      end

      it 'has the window from the start, and in the next row', :aggregate_failures do
        expect(window.start_drawing).to be(true)
        expect(window.next_row).to eq(0)
      end

      it 'has no window if it went off' do
        window.control = 0

        expect(window.start_drawing).to be(false)
      end

      it 'has one more row if it went off and on', :aggregate_failures do
        window.control = 0
        window.control = 0b0010_0000

        expect(window.start_drawing).to be(true)
        expect(window.next_row).to eq(1)
      end

      it 'has no more rows if LCDC changes and the window stays on' do
        window.control = 0b1010_0000

        expect(window.next_row).to eq(0)
      end
    end

    context 'when the last line of a frame ended with a WX of 166' do
      subject(:window) { described_class.new(window_x: 166, window_y: 100, control: 0b0010_0000) }

      before do
        window.reach_line(100)
        window.finish_line(true)
        window.reach_line(0)
      end

      it 'has the window from the start of the next frame, and in its first row', :aggregate_failures do
        expect(window.start_drawing).to be(true)
        expect(window.next_row).to eq(0)
      end
    end

    context 'when a line ended with a WX of 166 and the window off' do
      subject(:window) { described_class.new(window_x: 166, window_y: 0, control: 0b0010_0000) }

      before { window.reach_line(0) }

      it 'has no window from the start' do
        window.control = 0
        window.finish_line(false)

        expect(window.start_drawing).to be(false)
      end

      it 'uses no row while the window stays off' do
        window.control = 0
        window.finish_line(false)
        window.control = 0b1000_0000

        expect(window.next_row).to eq(0)
      end

      it 'has the window if it went on, and in its second row', :aggregate_failures do
        window.control = 0
        window.finish_line(false)
        window.control = 0b0010_0000

        expect(window.start_drawing).to be(true)
        expect(window.next_row).to eq(1)
      end
    end
  end

  # The LCD goes on again in the line 0, which may be the one in which it went off.
  describe '#restart' do
    context 'when the line 0 is not that of WY any more' do
      subject(:window) { described_class.new(window_x: 7 + 20, window_y: 0, control: 0b0010_0000) }

      before { window.reach_line(0) }

      it 'forgets that the frame had reached the window', :aggregate_failures do
        window.window_y = 50

        expect { window.restart }.to change(window, :start_column).from(20).to(described_class::NOWHERE)
        expect { window.reach_line(0) }.not_to change(window, :start_column)
      end
    end

    context 'when the line 0 is that of WY' do
      subject(:window) { described_class.new(window_x: 7 + 20, window_y: 0, control: 0b0010_0000) }

      before { window.reach_line(0) }

      it 'compares that line again, and counts the rows from 0', :aggregate_failures do
        window.next_row
        window.restart
        window.reach_line(0)

        expect(window).to have_attributes(start_column: 20, next_row: 0)
      end
    end

    context 'when the window waited for the next line' do
      subject(:window) { described_class.new(window_x: 166, window_y: 0, control: 0b0010_0000) }

      before do
        window.reach_line(0)
        window.finish_line(true)
      end

      it 'does not wait any more' do
        window.restart

        expect(window.start_drawing).to be(false)
      end
    end
  end
end

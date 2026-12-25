# frozen_string_literal: true

# The writes to STAT and to LYC on the Color. The lines end 254 dots after their start, and the interrupt of mode 0 comes
# a dot later. Gambatte's `lycEnable`, `m0enable`, `m2enable`, `m1` and `miscmstatirq` judge the dots
# (https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests).
RSpec.describe Ruby::Gbc::Cgb::StatInterrupt do
  describe '#write' do
    subject(:stat) { described_class.new(timing:, interrupts:) }

    let(:timing) { Ruby::Gbc::Cgb::FrameTiming.new(position: 0, renderer: FixedLineEnds.new(254)) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }

    before { stat.compare_with(0, 7) }

    # "Because the GBC in DMG mode does not have this quirk, two games that depend on this quirk (Ocean's Road Rash and
    # Vic Tokai's Xerd no Densetsu) will not run on a GBC": https://gbdev.io/pandocs/STAT.html#spurious-stat-interrupts
    context 'when a source holds that the value does not select' do
      it 'requests nothing' do
        stat.write(300, 0)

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

    context 'when the value selects a source that holds' do
      context 'but the wire is high already' do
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

      context 'and the wire is low' do
        it 'requests the interrupt' do
          stat.write(300, 0b0000_1000)

          expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
        end
      end
    end

    context 'when the value selects mode 0' do
      context 'and mode 0 starts 2 dots later' do
        it 'requests the interrupt' do
          stat.write(253, 0b0000_1000)

          expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
        end
      end

      context 'and mode 0 starts 3 dots later' do
        it 'waits for it', :aggregate_failures do
          stat.write(252, 0b0000_1000)
          expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)

          stat.catch_up(255)
          expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
        end
      end
    end

    context 'when the value no longer selects mode 0' do
      before { stat.write(100, 0b0000_1000) }

      context 'and mode 0 starts 2 dots later' do
        it 'still requests the interrupt' do
          stat.write(253, 0)

          expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
        end
      end

      context 'and mode 0 starts 3 dots later' do
        it 'requests nothing' do
          stat.write(252, 0)
          stat.catch_up(300)

          expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
        end
      end
    end

    # Mode 2 asks for its interrupt in the very dot in which the line starts, here the 456.
    context 'when the value selects mode 2' do
      context 'and it asked for the interrupt in the dot of the write' do
        it 'requests the interrupt' do
          stat.write(456, 0b0010_0000)

          expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
        end
      end

      context 'and it asked for the interrupt before the write' do
        it 'requests nothing' do
          stat.write(457, 0b0010_0000)

          expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
        end
      end

      context 'and mode 0 keeps the wire high until then' do
        before do
          stat.write(100, 0b0000_1000)
          stat.catch_up(255)
          interrupts.write(0xFF0F, 0)
        end

        it 'requests nothing' do
          stat.write(453, 0b0010_1000)
          stat.catch_up(460)

          expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
        end
      end

      # The wire is low between the two modes. Gambatte's `m2enable/late_enable_after_lycint_2` judges it.
      context 'and mode 0 kept the wire high until then' do
        before do
          stat.write(100, 0b0000_1000)
          stat.catch_up(255)
          interrupts.write(0xFF0F, 0)
        end

        it 'requests the interrupt' do
          stat.write(456, 0b0010_1000)

          expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
        end
      end
    end

    context 'when the value no longer selects mode 2' do
      before { stat.write(100, 0b0010_0000) }

      context 'and it would ask for the interrupt in the next dot' do
        it 'requests nothing' do
          stat.write(455, 0)
          stat.catch_up(500)

          expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
        end
      end
    end

    # Gambatte's `lycEnable`, `m0enable` and `m1` with `ds` in their names judge it.
    context 'when the speed is the double' do
      before { stat.speed_changed(double: true) }

      it 'counts at once: mode 0 a dot later is still to come', :aggregate_failures do
        stat.write(254, 0b0000_1000)
        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)

        stat.catch_up(255)
        expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
      end

      it('requests what holds already') do
        stat.write(255, 0b0000_1000)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
      end
    end

    context 'when the speed is the normal one again' do
      before do
        stat.speed_changed(double: true)
        stat.speed_changed(double: false)
      end

      it('counts 2 dots later') do
        stat.write(253, 0b0000_1000)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
      end
    end
  end

  describe '#compare_with' do
    subject(:stat) { described_class.new(timing:, interrupts:) }

    let(:timing) { Ruby::Gbc::Cgb::FrameTiming.new(position: 0, renderer: FixedLineEnds.new(254)) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }

    # The sources are LYC and mode 0, and no line is the 200.
    before do
      stat.compare_with(0, 200)
      stat.write(100, 0b0100_1000)
    end

    context 'when the line is not the new value' do
      before do
        stat.catch_up(400)
        interrupts.write(0xFF0F, 0)
      end

      it 'requests nothing', :aggregate_failures do
        stat.compare_with(500, 7)
        stat.catch_up(505)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
        expect(stat.compared_line).to eq(7)
      end
    end

    context 'when the line is the new value' do
      context 'and it was the old one too' do
        before do
          stat.compare_with(500, 1)
          stat.catch_up(505)
          interrupts.write(0xFF0F, 0)
        end

        it 'requests nothing' do
          stat.compare_with(600, 1)
          stat.catch_up(605)

          expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
        end
      end

      context 'and it was not the old one' do
        before do
          stat.catch_up(400)
          interrupts.write(0xFF0F, 0)
        end

        # A CPU looks 4 dots ahead, and has to see it only in the machine cycle in which it comes.
        it 'requests the interrupt 5 dots later, and not before', :aggregate_failures do
          stat.compare_with(500, 1)
          stat.catch_up(504)
          expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)

          stat.catch_up(505)
          expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
        end
      end
    end

    # The wire has the line 1 from the dot 458 on.
    context 'when the line of the old value starts after the write' do
      before do
        stat.compare_with(110, 1)
        stat.write(200, 0b0100_0000)
      end

      context 'and that is up to 5 dots later' do
        it 'still requests its interrupt' do
          stat.compare_with(453, 9)
          stat.catch_up(458)

          expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
        end
      end

      context 'and that is 6 dots later' do
        it 'requests nothing' do
          stat.compare_with(452, 9)
          stat.catch_up(500)

          expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
        end
      end
    end

    context 'when another source starts right when the value changes' do
      it 'requests that interrupt in its dot, and not before', :aggregate_failures do
        stat.compare_with(250, 200)
        stat.catch_up(254)
        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)

        stat.catch_up(255)
        expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
      end
    end

    # Mode 0 asks for its interrupt at the dot 456 + 255, which is 711. The wire has the new value only from the dot
    # after it changes on.
    context 'when mode 0 starts after the value changes to that of the line' do
      context 'and that is a dot later, when the wire still has the old one' do
        before do
          stat.compare_with(705, 1)
          stat.catch_up(710)
          interrupts.write(0xFF0F, 0)
        end

        it 'requests the interrupt again' do
          stat.catch_up(711)

          expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
        end
      end

      context 'and that is some dots later' do
        before do
          stat.compare_with(700, 1)
          stat.catch_up(705)
          interrupts.write(0xFF0F, 0)
        end

        it 'requests nothing more' do
          stat.catch_up(711)

          expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
        end
      end
    end

    context 'when the line is the new value at double speed' do
      before do
        stat.speed_changed(double: true)
        stat.catch_up(400)
        interrupts.write(0xFF0F, 0)
      end

      it 'requests the interrupt a dot after the write', :aggregate_failures do
        stat.compare_with(500, 1)
        stat.catch_up(500)
        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)

        stat.catch_up(501)
        expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
      end
    end
  end

  # Gambatte's `lcd_offset` judges when the line of LYC starts, and `m1/lycint143_*` that nothing is compared before it
  # (https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests).
  describe '#catch_up' do
    subject(:stat) { described_class.new(timing:, interrupts:) }

    let(:timing) { Ruby::Gbc::Cgb::FrameTiming.new(position: 0, renderer: FixedLineEnds.new(254)) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }

    context 'when the line of LYC starts' do
      before do
        stat.compare_with(0, 1)
        stat.write(100, 0b0100_0000)
      end

      it 'requests the interrupt 2 dots after the start of the line', :aggregate_failures do
        stat.catch_up(457)
        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)

        stat.catch_up(458)
        expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
      end
    end

    # LYC is compared with 0 in the middle of the line 153, which starts at the dot 69 768.
    context 'when LYC is 0 and the last line gets to its middle' do
      before do
        stat.compare_with(0, 0)
        stat.write(100, 0b0100_0000)
        stat.catch_up(1000)
        interrupts.write(0xFF0F, 0)
      end

      it 'requests the interrupt 10 dots after the start of the line', :aggregate_failures do
        stat.catch_up(69_777)
        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)

        stat.catch_up(69_778)
        expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
      end
    end

    # Lines 143 and 144, which start at the dots 65 208 and 65 664. The other source is VBlank.
    context 'when VBlank starts after the line of LYC' do
      before do
        stat.compare_with(0, 143)
        stat.write(100, 0b0101_0000)
        stat.catch_up(65_300)
        interrupts.write(0xFF0F, 0)
      end

      it 'requests the interrupt again, because the wire was low in between' do
        stat.catch_up(65_666)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
      end
    end

    # Gambatte's `lcdirq_precedence/lcdirqprecedence_lycirq_ly44_lcdstat68` judges it.
    context 'when mode 2 starts before the line of LYC' do
      before do
        stat.compare_with(0, 1)
        stat.write(100, 0b0110_0000)
        stat.catch_up(456)
        interrupts.write(0xFF0F, 0)
      end

      it 'requests nothing more, because mode 2 holds until then' do
        stat.catch_up(500)

        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
      end
    end
  end
end

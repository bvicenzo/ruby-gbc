# frozen_string_literal: true

# The registers: https://gbdev.io/pandocs/LCDC.html, https://gbdev.io/pandocs/STAT.html. A frame has 70 224 dots, and
# VBlank starts at the line 144: https://gbdev.io/pandocs/Rendering.html. The dots within a line are those of the table
# of plans/10-ppu-registers-and-timing.md.
RSpec.describe Ruby::Gbc::Ppu do
  # A console that is turned on, before its boot ROM turns the LCD on (plans/33-optional-boot-roms.md, decision 6).
  describe '#initialize' do
    context 'when the LCD is off in the state that it starts from' do
      subject(:ppu) { described_class.new(clock:, interrupts:, picture:, state:) }

      let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }
      let(:interrupts) { Ruby::Gbc::InterruptController.new }
      let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3], blank: 7) }
      let(:state) { described_class::State.new(position: 0, registers: { 0xFF48 => 0xFF }) }

      # https://gbdev.io/pandocs/LCDC.html#lcdc7--lcd-enable
      it 'is in no line and in no mode, and the CPU reaches video RAM', :aggregate_failures do
        ppu
        allow(clock).to receive(:elapsed_dots).and_return((2 * 456) + 100)
        ppu.video_memory.write(0x8000, 0xAB)

        expect(ppu.read(0xFF44)).to eq(0)
        expect(ppu.read(0xFF41) & 0b11).to eq(0)
        expect(ppu.video_memory.read(0x8000)).to eq(0xAB)
      end

      it 'has a blank frame at the end of the time of one, with no VBlank', :aggregate_failures do
        ppu
        allow(clock).to receive(:elapsed_dots).and_return(70_224)
        ppu.catch_up

        expect(ppu.frames).to eq(1)
        expect(ppu.frame_buffer).to all(eq(7))
        expect(interrupts.read(0xFF0F)).to eq(0xE0)
      end

      it 'has a VBlank after a program turns the LCD on', :aggregate_failures do
        ppu
        allow(clock).to receive(:elapsed_dots).and_return(1000)
        ppu.write(0xFF40, 0x80)
        allow(clock).to receive(:elapsed_dots).and_return(1000 + (145 * 456))
        ppu.catch_up

        expect(ppu.frames).to eq(1)
        expect(interrupts.read(0xFF0F)).to eq(0xE1)
      end
    end
  end

  describe '#read' do
    subject(:ppu) { described_class.new(clock:, interrupts:, picture:) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: (2 * 456) + 100) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }

    context 'when the register is LY' do
      it('is the line') { expect(ppu.read(0xFF44)).to eq(2) }
    end

    context 'when the register is STAT' do
      it('has the mode') { expect(ppu.read(0xFF41)).to eq(0b1000_0011) }
    end

    context 'when the register is LYC' do
      before { ppu.write(0xFF45, 0x12) }

      it { expect(ppu.read(0xFF45)).to eq(0x12) }
    end

    context 'when the register is one that only keeps its value' do
      before do
        ppu.write(0xFF42, 0x12)
        ppu.write(0xFF4B, 0x34)
      end

      it('gives what was written', :aggregate_failures) do
        expect(ppu.read(0xFF42)).to eq(0x12)
        expect(ppu.read(0xFF4B)).to eq(0x34)
      end
    end

    # Games ask for the line in tight loops (docs/architecture.md, Clock model).
    context 'when a program asks for the line again and again' do
      it 'creates no object' do
        bus = Ruby::Gbc::Bus.new(mapper: nil)
        interrupts = Ruby::Gbc::InterruptController.new
        ppu = described_class.new(clock: bus, interrupts:, picture: Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]))

        expect { ppu.read(0xFF44) }.to allocate_nothing
      end

      it 'leaves what was pending as it was' do
        allow(clock).to receive(:elapsed_dots).and_return(200_000)

        expect { ppu.read(0xFF44) }.not_to change(ppu, :deadline)
      end
    end
  end

  describe '#write' do
    subject(:ppu) { described_class.new(clock:, interrupts:, picture:) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 1000) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }

    before { interrupts.attach(ppu) }

    context 'when the register is LY' do
      it 'changes nothing' do
        ppu.write(0xFF44, 0x12)

        expect(ppu.read(0xFF44)).to eq(2)
      end
    end

    context 'when the register is STAT' do
      it 'tells the interrupt controller when the interrupt will come' do
        ppu.write(0xFF41, 0b0000_1000)

        expect(interrupts.next_deadline).to eq((2 * 456) + 254)
      end
    end

    context 'when the register is LCDC' do
      context 'and the LCD stays on' do
        it 'does not disturb the frame', :aggregate_failures do
          ppu.write(0xFF40, 0x81)

          expect(ppu.read(0xFF40)).to eq(0x81)
          expect(ppu.read(0xFF44)).to eq(2)
        end
      end

      context 'and the LCD goes off' do
        before { ppu.write(0xFF40, 0x11) }

        it 'stops at the line 0, in mode 0, with both memories free', :aggregate_failures do
          expect(ppu.read(0xFF44)).to eq(0)
          expect(ppu.read(0xFF41) & 0b11).to eq(0)
          ppu.object_memory.write(0xFE00, 0x12)
          expect(ppu.object_memory.read(0xFE00)).to eq(0x12)
        end
      end

      context 'and the LCD goes on' do
        before do
          ppu.write(0xFF40, 0x11)
          allow(clock).to receive(:elapsed_dots).and_return(5000)
          ppu.write(0xFF40, 0x91)
        end

        it 'starts a frame, at the dot 4 of the line 0' do
          allow(clock).to receive(:elapsed_dots).and_return(5000 + 452)

          expect(ppu.read(0xFF44)).to eq(1)
        end

        it 'has a VBlank when the line 144 comes' do
          expect(ppu.deadline).to eq(5000 + (144 * 456) - 2)
        end
      end

      context 'and the LCD goes on with the line 0 in LYC' do
        before do
          ppu.write(0xFF45, 5)
          ppu.write(0xFF40, 0x11)
          ppu.write(0xFF41, 0b0100_0000)
          ppu.write(0xFF45, 0)
          interrupts.write(0xFF0F, 0)
          ppu.write(0xFF40, 0x91)
        end

        it('requests the interrupt of STAT') { expect(interrupts.read(0xFF0F)).to eq(0b1110_0010) }
      end
    end
  end

  describe '#catch_up' do
    subject(:ppu) { described_class.new(clock:, interrupts:, picture:) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }

    context 'when VBlank did not start' do
      it 'requests nothing', :aggregate_failures do
        expect { ppu.catch_up((144 * 456) + 1) }.not_to change(ppu, :frames)
        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
      end
    end

    context 'when VBlank starts' do
      it 'ends the frame, requests the interrupt, and waits for the next', :aggregate_failures do
        expect { ppu.catch_up((144 * 456) + 2) }.to change(ppu, :frames).by(1)
        expect(interrupts.read(0xFF0F)).to eq(0b1110_0001)
        expect(ppu.deadline).to eq((144 * 456) + 2 + 70_224)
      end
    end

    context 'when a source of STAT starts' do
      before { ppu.write(0xFF41, 0b0000_1000) }

      it 'requests its interrupt, and ends no frame', :aggregate_failures do
        expect { ppu.catch_up(255) }.not_to change(ppu, :frames)
        expect(interrupts.read(0xFF0F)).to eq(0b1110_0010)
        expect(ppu.deadline).to eq(456 + 254)
      end
    end

    # LCD-bound interrupts "will not trigger while the LCD is off":
    # https://gbdev.io/pandocs/Accessing_VRAM_and_OAM.html. The time of a frame still counts (plan 10, decision 1).
    context 'when the LCD is off' do
      before do
        ppu.catch_up((144 * 456) + 2)
        interrupts.write(0xFF0F, 0)
        allow(clock).to receive(:elapsed_dots).and_return(66_000)
        ppu.write(0xFF40, 0x11)
      end

      it 'ends a frame when the time of one has passed, with no interrupt', :aggregate_failures do
        expect { ppu.catch_up((144 * 456) + 1 + 70_224) }.not_to change(ppu, :frames)
        expect { ppu.catch_up((144 * 456) + 2 + 70_224) }.to change(ppu, :frames).by(1)
        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
        expect(ppu.deadline).to eq((144 * 456) + 2 + (2 * 70_224))
      end
    end

    # A frame in which the LCD goes on again lasts to the next VBlank, so it can be longer than the others.
    context 'when the LCD goes off more than a frame after the last one ended' do
      before do
        ppu.catch_up((144 * 456) + 2)
        [70_000, 130_000, 140_000].zip([0x11, 0x91, 0x11]) do |dot, value|
          allow(clock).to receive(:elapsed_dots).and_return(dot)
          ppu.write(0xFF40, value)
        end
      end

      it('ends the frame at once, and only one') { expect { ppu.catch_up(140_000) }.to change(ppu, :frames).by(1) }
    end
  end

  # The boot ROM of the Color chose the mode of the game (plans/33-optional-boot-roms.md, decision 2).
  describe '#draw_with' do
    subject(:ppu) { described_class.new(clock:, interrupts:, picture:, state:, model: Ruby::Gbc::Cgb) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }
    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 0, 0, 0]) }
    let(:other_picture) { Ruby::Gbc::Ppu::Picture.new(shades: [4, 5, 6, 7], blank: 9) }

    before { (0x8000..0x800F).each { |address| ppu.video_memory.write(address, 0xFF) } }

    context 'when the LCD is on' do
      let(:state) { described_class::State.new(position: 0, registers: { 0xFF40 => 0x91, 0xFF47 => 0b11_10_01_00 }) }

      before do
        allow(clock).to receive(:elapsed_dots).and_return((100 * 456) + 300)
        ppu.draw_with(model: Ruby::Gbc::Cgb::NonCgbMode, picture: other_picture)
      end

      it 'draws the whole frame as the other model does, with the memory and the registers that it had' do
        ppu.catch_up((144 * 456) + 4)

        expect(ppu.frame_buffer).to all(eq(7)).and have_attributes(size: 160 * 144)
      end

      it 'is in the same place of the frame, and knows that its line was drawn', :aggregate_failures do
        expect(ppu.read(0xFF44)).to eq(100)
        expect(ppu.read(0xFF41) & 0b11).to eq(0)
      end
    end

    context 'when the LCD is off' do
      let(:state) { described_class::State.new(position: 0, registers: { 0xFF47 => 0b11_10_01_00 }) }

      before { ppu.draw_with(model: Ruby::Gbc::Cgb::NonCgbMode, picture: other_picture) }

      it 'still shows nothing' do
        ppu.catch_up(70_224)

        expect(ppu.frame_buffer).to all(eq(9))
      end
    end
  end

  # A frame ends when VBlank starts, 2 dots after the line 144 does. The background is all of the tile 0, which here
  # goes from the colour number 0 to the 3.
  describe '#frame_buffer' do
    subject!(:ppu) { described_class.new(clock:, interrupts:, picture:, state:) }

    let(:picture) { Ruby::Gbc::Ppu::Picture.new(shades: [0, 1, 2, 3]) }
    let(:state) { described_class::State.new(position:, registers:) }
    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }

    # The palette makes all of a drawn frame black.
    context 'when the clock started in the middle of a frame' do
      let(:position) { 100 * 456 }
      let(:registers) { { 0xFF40 => 0b1001_0001, 0xFF47 => 0b11_11_11_11 } }

      it 'has nothing at the end of that frame, and the picture at the end of the next', :aggregate_failures do
        expect { ppu.catch_up((44 * 456) + 4) }.not_to(change { ppu.frame_buffer.uniq })
        expect { ppu.catch_up((44 * 456) + 70_224 + 4) }.to change { ppu.frame_buffer.uniq }.from([0]).to([3])
      end
    end

    context 'when no frame ended' do
      let(:position) { 0 }
      let(:registers) { { 0xFF40 => 0b1001_0001, 0xFF47 => 0b11_10_01_00 } }

      it('is all white') { expect(ppu.frame_buffer).to all(eq(0)).and have_attributes(size: 160 * 144) }
    end

    # The only black tile of the map is in its second row and second column.
    context 'when the clock started with a scroll' do
      let(:position) { 0 }
      let(:registers) { { 0xFF40 => 0b1001_0001, 0xFF42 => 8, 0xFF43 => 8, 0xFF47 => 0b11_10_01_00 } }

      it 'has the picture moved by it' do
        (0x8010..0x801F).each { |address| ppu.video_memory.write(address, 0xFF) }
        ppu.video_memory.write(0x9821, 1)
        ppu.catch_up((144 * 456) + 4)

        expect(ppu.frame_buffer.first(9)).to eq(([3] * 8) + [0])
      end
    end

    # The end of the line 9, after its mode 3.
    context 'when video RAM changes in the middle of the frame' do
      let(:position) { 0 }
      let(:registers) { { 0xFF40 => 0b1001_0001, 0xFF47 => 0b11_10_01_00 } }

      before { allow(clock).to receive(:elapsed_dots).and_return((9 * 456) + 300) }

      it 'has what was there before in the lines above, and what is there now in those below', :aggregate_failures do
        (0x8000..0x800F).each { |address| ppu.video_memory.write(address, 0xFF) }
        ppu.catch_up((144 * 456) + 4)

        expect(ppu.frame_buffer.first(10 * 160)).to all(eq(0))
        expect(ppu.frame_buffer.drop(10 * 160)).to all(eq(3))
      end
    end

    context 'when a register of the picture changes in the middle of the frame' do
      let(:position) { 0 }
      let(:registers) { { 0xFF40 => 0b1001_0001, 0xFF47 => 0b11_10_01_00 } }

      before { allow(clock).to receive(:elapsed_dots).and_return((9 * 456) + 300) }

      it 'has the old palette above, and the new one below', :aggregate_failures do
        ppu.write(0xFF47, 0b11_10_01_10)
        ppu.catch_up((144 * 456) + 4)

        expect(ppu.frame_buffer.first(10 * 160)).to all(eq(0))
        expect(ppu.frame_buffer.drop(10 * 160)).to all(eq(2))
      end

      # The first tile of the row 1 of the map is black.
      it 'has the new vertical scroll below' do
        (0x8010..0x801F).each { |address| ppu.video_memory.write(address, 0xFF) }
        ppu.video_memory.write(0x9820, 1)
        ppu.write(0xFF42, 256 - 2)
        ppu.catch_up((144 * 456) + 4)

        expect(ppu.frame_buffer.each_slice(160).map(&:first)).to eq(([0] * 10) + ([3] * 8) + ([0] * 126))
      end

      it 'has the new horizontal scroll below' do
        (0x8010..0x801F).each { |address| ppu.video_memory.write(address, 0xFF) }
        ppu.video_memory.write(0x9841, 1)
        ppu.write(0xFF43, 8)
        ppu.catch_up((144 * 456) + 4)

        expect(ppu.frame_buffer[16 * 160, 9]).to eq(([3] * 8) + [0])
      end

      it 'has the new background below' do
        (0x8010..0x801F).each { |address| ppu.video_memory.write(address, 0xFF) }
        (0x9C00..0x9FFF).each { |address| ppu.video_memory.write(address, 1) }
        ppu.write(0xFF40, 0b1001_1001)
        ppu.catch_up((144 * 456) + 4)

        expect(ppu.frame_buffer.drop(10 * 160)).to all(eq(3))
      end
    end

    # LCDC has 1001_0011: the objects are on. The tile 1 has only the colour number 3, and the background the tile 0.
    context 'when there are objects' do
      let(:position) { 144 * 456 }
      let(:registers) { { 0xFF40 => 0b1001_0011, 0xFF47 => 0b11_10_01_00 } }

      before { allow(clock).to receive(:elapsed_dots).and_return(300) }

      it 'has each of them in its place, with its palette', :aggregate_failures do
        (0x8010..0x801F).each { |address| ppu.video_memory.write(address, 0xFF) }
        [16 + 9, 8, 1, 0].each_with_index { |byte, place| ppu.object_memory.write(0xFE00 + place, byte) }
        [16 + 9, 16, 1, 0b0001_0000].each_with_index { |byte, place| ppu.object_memory.write(0xFE04 + place, byte) }
        ppu.write(0xFF48, 0b10_00_00_00)
        ppu.write(0xFF49, 0b01_00_00_00)
        ppu.catch_up((154 * 456) + 4)

        expect(ppu.frame_buffer.first(9 * 160)).to all(eq(0))
        expect(ppu.frame_buffer[9 * 160, 17]).to eq(([2] * 8) + ([1] * 8) + [0])
      end
    end

    # The palettes of the objects are not written after the clock starts.
    context 'when there is an object and its palette is the one of the start' do
      let(:position) { 0 }
      let(:registers) { { 0xFF40 => 0b1001_0011, 0xFF47 => 0b11_10_01_00, 0xFF49 => 0b00_01_00_00 } }

      it 'has the shades of that palette' do
        (0x8010..0x801F).step(2) { |address| ppu.video_memory.write(address + 1, 0xFF) }
        [16 + 9, 8, 1, 0b0001_0000].each_with_index { |byte, place| ppu.object_memory.write(0xFE00 + place, byte) }
        ppu.catch_up((144 * 456) + 4)

        expect(ppu.frame_buffer[9 * 160, 9]).to eq(([1] * 8) + [0])
      end
    end

    # The tall object is in the first 16 lines, and it moves at the end of the line 9, after its mode 3.
    context 'when object memory changes in the middle of the frame' do
      let(:position) { 0 }
      let(:registers) { { 0xFF40 => 0b1001_0110, 0xFF47 => 0b11_10_01_00, 0xFF48 => 0b11_10_01_00 } }

      it 'has the object where it was in the lines above, and where it is now in those below' do
        (0x8020..0x803F).each { |address| ppu.video_memory.write(address, 0xFF) }
        [16, 8, 2, 0].each_with_index { |byte, place| ppu.object_memory.write(0xFE00 + place, byte) }
        allow(clock).to receive(:elapsed_dots).and_return((9 * 456) + 300)
        ppu.object_memory.write(0xFE01, 8 + 100)
        ppu.catch_up((144 * 456) + 4)

        columns = ppu.frame_buffer.each_slice(160).first(17).map { |line| line.index(3) }
        expect(columns).to eq(([0] * 10) + ([100] * 6) + [nil])
      end
    end

    # The window is on from the start, with its map the second, and out of the screen.
    context 'when the position of the window changes in the middle of the frame' do
      let(:position) { 0 }
      let(:registers) { { 0xFF40 => 0b1111_0001, 0xFF47 => 0b11_10_01_00, 0xFF4A => 0xFF, 0xFF4B => 0xFF } }

      before { allow(clock).to receive(:elapsed_dots).and_return((9 * 456) + 300) }

      it 'has the window from that line and column on', :aggregate_failures do
        (0x8010..0x801F).each { |address| ppu.video_memory.write(address, 0xFF) }
        (0x9C00..0x9FFF).each { |address| ppu.video_memory.write(address, 1) }
        ppu.write(0xFF4A, 20)
        ppu.write(0xFF4B, 7 + 100)
        ppu.catch_up((144 * 456) + 4)

        expect(ppu.frame_buffer.first(20 * 160)).to all(eq(0))
        expect(ppu.frame_buffer.drop(20 * 160).each_slice(160)).to all(eq(([0] * 100) + ([3] * 60)))
      end
    end

    # https://gbdev.io/pandocs/LCDC.html#lcdc7--lcd-enable: the screen is blank while the LCD is off, and in the first
    # frame after it goes on. The palette makes all of a drawn frame black.
    context 'when the LCD is off' do
      let(:position) { 0 }
      let(:registers) { { 0xFF40 => 0b1001_0001, 0xFF47 => 0b11_11_11_11 } }

      # Two frames are drawn first, so that no white is left in any buffer.
      before do
        ppu.catch_up((144 * 456) + 70_224 + 4)
        allow(clock).to receive(:elapsed_dots).and_return((144 * 456) + 70_224 + 100)
      end

      it 'goes white when the time of the frame passes, and stays so', :aggregate_failures do
        ppu.write(0xFF40, 0)

        expect { ppu.catch_up((144 * 456) + (2 * 70_224) + 4) }.to change { ppu.frame_buffer.uniq }.from([3]).to([0])
        expect { ppu.catch_up((144 * 456) + (3 * 70_224) + 4) }.not_to(change { ppu.frame_buffer.uniq })
        expect { ppu.catch_up((144 * 456) + (4 * 70_224) + 4) }.not_to(change { ppu.frame_buffer.uniq })
      end
    end

    context 'when the LCD goes on again' do
      let(:position) { 0 }
      let(:registers) { { 0xFF40 => 0, 0xFF47 => 0b11_11_11_11 } }

      it 'has nothing in the first frame, and the picture in the second', :aggregate_failures do
        ppu.write(0xFF40, 0)
        ppu.write(0xFF40, 0b1001_0001)

        expect { ppu.catch_up((144 * 456) + 4) }.not_to(change { ppu.frame_buffer.uniq })
        expect { ppu.catch_up((144 * 456) + 70_224 + 4) }.to change { ppu.frame_buffer.uniq }.from([0]).to([3])
      end
    end
  end
end

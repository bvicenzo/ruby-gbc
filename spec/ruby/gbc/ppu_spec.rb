# frozen_string_literal: true

# The registers: https://gbdev.io/pandocs/LCDC.html, https://gbdev.io/pandocs/STAT.html. A frame has 70 224 dots, and
# VBlank starts at the line 144: https://gbdev.io/pandocs/Rendering.html. The dots within a line are those of the table
# of plans/10-ppu-registers-and-timing.md.
RSpec.describe Ruby::Gbc::Ppu do
  describe '#read' do
    subject(:ppu) { described_class.new(clock:, interrupts: Ruby::Gbc::InterruptController.new, position: 0) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: (2 * 456) + 100) }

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
        ppu = described_class.new(clock: bus, interrupts: Ruby::Gbc::InterruptController.new, position: 0)

        expect { ppu.read(0xFF44) }.to allocate_nothing
      end

      it 'leaves what was pending as it was' do
        allow(clock).to receive(:elapsed_dots).and_return(200_000)

        expect { ppu.read(0xFF44) }.not_to change(ppu, :deadline)
      end
    end
  end

  describe '#write' do
    subject(:ppu) { described_class.new(clock:, interrupts:, position: 0) }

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

        expect(interrupts.next_deadline).to eq((2 * 456) + 255)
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
    subject(:ppu) { described_class.new(clock:, interrupts:, position: 0) }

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
        expect(ppu.deadline).to eq(456 + 255)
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
end

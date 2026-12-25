# frozen_string_literal: true

# https://gbdev.io/pandocs/Joypad_Input.html. A wire is low, and its bit 0, while a button of a selected group is held.
# The bit 4 selects the directions and the bit 5 the buttons, each when it is 0. The two highest bits read 1.
RSpec.describe Ruby::Gbc::Joypad do
  describe '#initialize' do
    context 'when the boot ROM left no group selected' do
      subject(:joypad) do
        described_class.new(interrupts: Ruby::Gbc::InterruptController.new, selection: 0b0011_0000)
      end

      it('shows no button that is held') do
        expect { joypad.buttons = 0xFF }.not_to change { joypad.read(0xFF00) }.from(0b1111_1111)
      end
    end
  end

  describe '#read' do
    subject(:joypad) { described_class.new(interrupts: Ruby::Gbc::InterruptController.new) }

    # https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers
    context 'when the console has just started' do
      it('selects both groups, and nothing is held') { expect(joypad.read(0xFF00)).to eq(0b1100_1111) }
    end

    context 'when the directions are selected' do
      before { joypad.write(0xFF00, 0b0010_0000) }

      it 'has the bit 0 low while Right is held' do
        expect { joypad.buttons = described_class::RIGHT }
          .to change { joypad.read(0xFF00) }.from(0b1110_1111).to(0b1110_1110)
      end

      it 'has the bit 1 low while Left is held' do
        expect { joypad.buttons = described_class::LEFT }.to change { joypad.read(0xFF00) }.to(0b1110_1101)
      end

      it 'has the bit 2 low while Up is held' do
        expect { joypad.buttons = described_class::UP }.to change { joypad.read(0xFF00) }.to(0b1110_1011)
      end

      it 'has the bit 3 low while Down is held' do
        expect { joypad.buttons = described_class::DOWN }.to change { joypad.read(0xFF00) }.to(0b1110_0111)
      end

      it 'does not show A, B, Select and Start' do
        held = described_class::A | described_class::B | described_class::SELECT | described_class::START

        expect { joypad.buttons = held }.not_to(change { joypad.read(0xFF00) })
      end
    end

    context 'when the buttons are selected' do
      before { joypad.write(0xFF00, 0b0001_0000) }

      it 'has the bit 0 low while A is held' do
        expect { joypad.buttons = described_class::A }
          .to change { joypad.read(0xFF00) }.from(0b1101_1111).to(0b1101_1110)
      end

      it 'has the bit 1 low while B is held' do
        expect { joypad.buttons = described_class::B }.to change { joypad.read(0xFF00) }.to(0b1101_1101)
      end

      it 'has the bit 2 low while Select is held' do
        expect { joypad.buttons = described_class::SELECT }.to change { joypad.read(0xFF00) }.to(0b1101_1011)
      end

      it 'has the bit 3 low while Start is held' do
        expect { joypad.buttons = described_class::START }.to change { joypad.read(0xFF00) }.to(0b1101_0111)
      end

      it 'does not show the directions' do
        held = described_class::RIGHT | described_class::LEFT | described_class::UP | described_class::DOWN

        expect { joypad.buttons = held }.not_to(change { joypad.read(0xFF00) })
      end
    end

    context 'when both groups are selected' do
      before { joypad.write(0xFF00, 0b0000_0000) }

      it 'has a wire low if either of its two buttons is held' do
        joypad.buttons = described_class::RIGHT | described_class::A | described_class::START

        expect(joypad.read(0xFF00)).to eq(0b1100_0110)
      end
    end

    context 'when no group is selected' do
      before { joypad.write(0xFF00, 0b0011_0000) }

      it('shows nothing held') do
        expect { joypad.buttons = 0xFF }.not_to change { joypad.read(0xFF00) }.from(0b1111_1111)
      end
    end

    context 'when a button is let go' do
      it 'has its wire high again' do
        joypad.buttons = described_class::B

        expect { joypad.buttons = 0 }.to change { joypad.read(0xFF00) }.from(0b1100_1101).to(0b1100_1111)
      end
    end
  end

  describe '#write' do
    subject(:joypad) { described_class.new(interrupts:) }

    let(:interrupts) { Ruby::Gbc::InterruptController.new }

    it 'keeps only the two bits that select' do
      joypad.buttons = described_class::A

      expect { joypad.write(0xFF00, 0b0001_1111) }.to change { joypad.read(0xFF00) }.to(0b1101_1110)
    end

    # https://gbdev.io/pandocs/Interrupt_Sources.html#int-60--joypad-interrupt
    it 'requests the interrupt when it selects the group of a button that is held' do
      joypad.write(0xFF00, 0b0001_0000)
      joypad.buttons = described_class::UP

      expect { joypad.write(0xFF00, 0b0010_0000) }.to change { interrupts.read(0xFF0F) }.from(0xE0).to(0xF0)
    end

    it 'requests nothing when no wire goes low' do
      joypad.buttons = described_class::UP
      interrupts.write(0xFF0F, 0)

      expect { joypad.write(0xFF00, 0b0010_0000) }.not_to(change { interrupts.read(0xFF0F) })
    end
  end

  # https://gbdev.io/pandocs/Interrupt_Sources.html#int-60--joypad-interrupt: "when the number of pressed buttons becomes
  # non-zero", among those of the selected groups.
  describe '#buttons=' do
    subject(:joypad) { described_class.new(interrupts:) }

    let(:interrupts) { Ruby::Gbc::InterruptController.new }

    before { joypad.write(0xFF00, 0b0010_0000) }

    it 'requests the interrupt for a button of the selected group' do
      expect { joypad.buttons = described_class::DOWN }.to change { interrupts.read(0xFF0F) }.from(0xE0).to(0xF0)
    end

    it 'requests nothing for one of the other group' do
      expect { joypad.buttons = described_class::START }.not_to(change { interrupts.read(0xFF0F) })
    end

    it 'requests nothing while the button stays held, or is let go', :aggregate_failures do
      joypad.buttons = described_class::DOWN
      interrupts.write(0xFF0F, 0)

      expect { joypad.buttons = described_class::DOWN }.not_to(change { interrupts.read(0xFF0F) })
      expect { joypad.buttons = 0 }.not_to(change { interrupts.read(0xFF0F) })
    end

    # "It can only detect a key press if there are no other buttons pressed":
    # https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf, 7.3. SameBoy requests it here
    # (plans/15-joypad.md, decision 4).
    it 'requests nothing for another button while the first is held' do
      joypad.buttons = described_class::DOWN
      interrupts.write(0xFF0F, 0)

      expect { joypad.buttons = described_class::DOWN | described_class::LEFT }
        .not_to(change { interrupts.read(0xFF0F) })
    end
  end

  describe '#wire_low?' do
    subject(:joypad) { described_class.new(interrupts: Ruby::Gbc::InterruptController.new) }

    before { joypad.write(0xFF00, 0b0010_0000) }

    it 'is true only while a button of the selected group is held', :aggregate_failures do
      expect { joypad.buttons = described_class::A }.not_to change(joypad, :wire_low?).from(false)
      expect { joypad.buttons = described_class::UP }.to change(joypad, :wire_low?).to(true)
      expect { joypad.buttons = 0 }.to change(joypad, :wire_low?).to(false)
    end
  end
end

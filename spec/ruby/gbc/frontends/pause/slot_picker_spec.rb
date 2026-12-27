# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/pause'
require 'ruby/gbc/saves'

RSpec.describe Ruby::Gbc::Frontends::Pause::SlotPicker do
  describe '#choice' do
    let(:state_pictures) { instance_double(Ruby::Gbc::Saves::StatePictures, picture_of: nil) }
    let(:state_slots) do
      instance_double(Ruby::Gbc::Saves::StateSlots, written: [1], all: [0, 1], current: 0, choose: 'slot')
    end

    context 'when it is to save, and the slot is empty' do
      subject(:slot_picker) { described_class.new(:save_state, state_slots:, state_pictures:) }

      it 'is settled, and that slot is the current one', :aggregate_failures do
        expect(slot_picker.choice(Ruby::Gbc::Joypad::A)).to eq(:save_state)
        expect(state_slots).to have_received(:choose).with(0).once
      end
    end

    context 'when it is to load, and the slot is empty' do
      subject(:slot_picker) { described_class.new(:load_state, state_slots:, state_pictures:) }

      it { expect(slot_picker.choice(Ruby::Gbc::Joypad::A)).to be_nil }
    end

    context 'when it is to load, and the slot has a state' do
      subject(:slot_picker) { described_class.new(:load_state, state_slots:, state_pictures:) }

      it 'is settled, and that slot is the current one', :aggregate_failures do
        slot_picker.choice(Ruby::Gbc::Joypad::DOWN)

        expect(slot_picker.choice(Ruby::Gbc::Joypad::A)).to eq(:load_state)
        expect(state_slots).to have_received(:choose).with(1).once
      end
    end
  end

  describe '#picture' do
    subject(:slot_picker) { described_class.new(:load_state, state_slots:, state_pictures:) }

    let(:state_pictures) { instance_double(Ruby::Gbc::Saves::StatePictures) }

    before do
      allow(state_pictures).to receive(:picture_of).with(0).and_return(nil)
      allow(state_pictures).to receive(:picture_of).with(1).and_return([0x001F] * 23_040)
    end

    context 'when the slot in focus is empty' do
      let(:state_slots) { instance_double(Ruby::Gbc::Saves::StateSlots, written: [1], all: [0, 1], current: 0) }

      it 'says so, and marks those that are not' do
        expect(WrittenText.rows_of(slot_picker.picture)).to include(
          9 => '                 EMPTY',
          20 => '               LOAD STATE',
          23 => '  ▶SLOT 0',
          24 => '   SLOT 1                            ★'
        )
      end
    end

    context 'when the slot in focus has a state that cannot be used' do
      let(:state_slots) { instance_double(Ruby::Gbc::Saves::StateSlots, written: [0], all: [0, 1], current: 0) }

      it 'does not say that it is empty' do
        expect(WrittenText.rows_of(slot_picker.picture)[9].strip).to eq('NO PICTURE')
      end
    end

    context 'when the slot in focus has a state' do
      let(:state_slots) { instance_double(Ruby::Gbc::Saves::StateSlots, written: [1], all: [0, 1], current: 0) }

      it 'has the picture of it, which is made only once', :aggregate_failures do
        slot_picker.choice(Ruby::Gbc::Joypad::DOWN)

        expect(Array.new(2) { slot_picker.picture[(8 * 320) + 80, 160] }).to eq([[0x001F] * 160] * 2)
        expect(state_pictures).to have_received(:picture_of).with(1).once
      end
    end
  end
end

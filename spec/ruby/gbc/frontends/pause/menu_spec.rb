# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/pause'
require 'ruby/gbc/saves'

RSpec.describe Ruby::Gbc::Frontends::Pause::Menu do
  describe '#choice' do
    subject(:menu) do
      described_class.new(entries:, background: [0] * 23_040, presses:, state_slots:, state_pictures:)
    end

    let(:entries) { %i[resume save_state load_state quit] }
    let(:presses) { Ruby::Gbc::Frontends::Screens::ButtonPresses.new }
    let(:state_pictures) { instance_double(Ruby::Gbc::Saves::StatePictures, picture_of: nil) }
    let(:down) { Ruby::Gbc::Joypad::DOWN }
    let(:accept) { Ruby::Gbc::Joypad::A }

    context 'when an entry without slots is chosen' do
      let(:state_slots) { instance_double(Ruby::Gbc::Saves::StateSlots, written: [2]) }

      it 'is that' do
        buttons = [down, 0, down, 0, down, 0, accept]

        expect(buttons.map { |held| menu.choice(held) }).to eq([nil, nil, nil, nil, nil, nil, :quit])
      end
    end

    context 'when B is pressed' do
      let(:state_slots) { instance_double(Ruby::Gbc::Saves::StateSlots, written: []) }

      it('goes on') { expect(menu.choice(Ruby::Gbc::Joypad::B)).to eq(:resume) }
    end

    context 'when no slot has a state' do
      let(:state_slots) { instance_double(Ruby::Gbc::Saves::StateSlots, written: []) }

      it 'does not open the slots to load one' do
        [down, 0, down, 0, accept].each { |buttons| menu.choice(buttons) }

        expect(WrittenText.rows_of(menu.picture)).to include(10 => '   ▶LOAD STATE')
      end
    end

    context 'when saving a state is chosen' do
      let(:state_slots) do
        instance_double(Ruby::Gbc::Saves::StateSlots, written: [2], all: [0, 1, 2], current: 1, choose: 'slot 2')
      end

      before { [down, 0, accept, 0].each { |buttons| menu.choice(buttons) } }

      it 'asks for the slot, from the one that is current', :aggregate_failures do
        expect(WrittenText.rows_of(menu.picture)).to include(2 => '            ▶SLOT 1', 12 => ' SAVE STATE')
        expect(state_slots).not_to have_received(:choose)
      end

      it 'is that, once a slot is chosen, which is then the current one', :aggregate_failures do
        expect([down, 0, accept].map { |buttons| menu.choice(buttons) }).to eq([nil, nil, :save_state])
        expect(state_slots).to have_received(:choose).with(2).once
      end

      it 'comes back to the same entry with B, and chooses nothing', :aggregate_failures do
        expect(menu.choice(Ruby::Gbc::Joypad::B)).to be_nil
        expect(WrittenText.rows_of(menu.picture)).to include(9 => '   ▶SAVE STATE')
        expect(state_slots).not_to have_received(:choose)
      end
    end
  end

  describe '#picture' do
    subject(:menu) do
      described_class.new(
        entries: %i[resume quit],
        background: [0x7FFF] * 23_040,
        presses: Ruby::Gbc::Frontends::Screens::ButtonPresses.new
      )
    end

    it 'has the entries in a box, over what was there, darker', :aggregate_failures do
      picture = menu.picture

      expect(WrittenText.rows_of(picture)).to include(7 => '    MENU', 9 => '   ▶RESUME', 10 => '    QUIT')
      expect(picture.first).to eq(0x3DEF)
      expect(picture[(6 * 8 * 160) + 16]).to eq(Ruby::Gbc::Frontends::Screens::Colours::BACKGROUND)
    end

    it 'has the entries that cannot be chosen in another colour' do
      state_slots = instance_double(Ruby::Gbc::Saves::StateSlots, written: [])
      menu_of_states = described_class.new(
        entries: %i[resume load_state],
        background: [0] * 23_040,
        presses: Ruby::Gbc::Frontends::Screens::ButtonPresses.new,
        state_slots:
      )
      # The row of LOAD STATE, in lines of pixels.
      colours = menu_of_states.picture.each_slice(160).to_a[(10 * 8)...(11 * 8)].flat_map { |line| line[32, 80] }

      expect(colours.uniq - [Ruby::Gbc::Frontends::Screens::Colours::BACKGROUND])
        .to eq([Ruby::Gbc::Frontends::Screens::Colours::QUIET])
    end
  end
end

# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/held_over'

RSpec.describe Ruby::Gbc::Frontends::HeldOver do
  describe '#filter' do
    subject(:held_over) { described_class.new(before) }

    context 'when a button is still held' do
      let(:before) { Ruby::Gbc::Joypad::A }

      it 'leaves it out, and has the others' do
        expect(held_over.filter(Ruby::Gbc::Joypad::A | Ruby::Gbc::Joypad::B)).to eq(Ruby::Gbc::Joypad::B)
      end
    end

    context 'when a button was let go, and is held again' do
      let(:before) { Ruby::Gbc::Joypad::A | Ruby::Gbc::Joypad::B }

      it 'has that one' do
        held_over.filter(Ruby::Gbc::Joypad::B)

        expect(held_over.filter(Ruby::Gbc::Joypad::A | Ruby::Gbc::Joypad::B)).to eq(Ruby::Gbc::Joypad::A)
      end
    end

    # Held through the logo, it chooses the colours of the game.
    context 'when a direction is still held' do
      let(:before) { Ruby::Gbc::Joypad::LEFT }

      it('has it') { expect(held_over.filter(Ruby::Gbc::Joypad::LEFT)).to eq(Ruby::Gbc::Joypad::LEFT) }
    end
  end
end

# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/held_over'

RSpec.describe Ruby::Gbc::Frontends::HeldOver do
  describe '#filter' do
    subject(:held_over) { described_class.new(0b0011) }

    context 'when the buttons are still held' do
      it('leaves them out, and has the others') { expect(held_over.filter(0b0111)).to eq(0b0100) }
    end

    context 'when one of them was let go, and is held again' do
      it 'has that one' do
        held_over.filter(0b0001)

        expect(held_over.filter(0b0011)).to eq(0b0010)
      end
    end
  end
end

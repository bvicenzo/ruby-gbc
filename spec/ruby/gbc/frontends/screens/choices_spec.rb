# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/screens'

RSpec.describe Ruby::Gbc::Frontends::Screens::Choices do
  describe '#choice' do
    subject(:choices) { described_class.new(%i[resume load quit], unavailable: %i[load], focus: :resume) }

    context 'when B is pressed' do
      it 'goes back, whatever else is pressed' do
        expect(choices.choice(Ruby::Gbc::Joypad::B | Ruby::Gbc::Joypad::A)).to eq(described_class::BACK)
      end
    end

    context 'when nothing is pressed' do
      it { expect(choices.choice(0)).to be_nil }
    end

    context 'when the entry in focus cannot be chosen' do
      it 'chooses nothing', :aggregate_failures do
        choices.choice(Ruby::Gbc::Joypad::DOWN)

        expect(choices.focus).to eq(:load)
        expect(choices.choice(Ruby::Gbc::Joypad::A)).to be_nil
      end
    end

    context 'when A is pressed' do
      it('is the entry in focus') { expect(choices.choice(Ruby::Gbc::Joypad::A)).to eq(:resume) }
    end

    context 'when Start is pressed after some moves' do
      it 'is the entry where they ended' do
        [Ruby::Gbc::Joypad::DOWN, Ruby::Gbc::Joypad::DOWN, Ruby::Gbc::Joypad::DOWN].each { |down| choices.choice(down) }

        expect(choices.choice(Ruby::Gbc::Joypad::START)).to eq(:quit)
      end
    end

    context 'when up is pressed' do
      it 'goes to the entry before' do
        choices.choice(Ruby::Gbc::Joypad::DOWN)
        choices.choice(Ruby::Gbc::Joypad::UP)

        expect(choices.focus).to eq(:resume)
      end
    end
  end
end

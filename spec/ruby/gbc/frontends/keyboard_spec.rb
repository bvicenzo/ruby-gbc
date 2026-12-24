# frozen_string_literal: true

require 'ruby/gbc/frontends/keyboard'

RSpec.describe Ruby::Gbc::Frontends::Keyboard do
  describe '.buttons' do
    context 'when no key is held' do
      it { expect(described_class.buttons { false }).to eq(0) }
    end

    context 'when a key that is no button is held' do
      it { expect(described_class.buttons { |key| key == 'KEY_Q' }).to eq(0) }
    end

    context 'when the key of each button is held alone' do
      let(:keys) { %w[KEY_RIGHT KEY_LEFT KEY_UP KEY_DOWN KEY_X KEY_Z KEY_RIGHT_SHIFT KEY_ENTER] }
      let(:buttons) do
        [
          Ruby::Gbc::Joypad::RIGHT,
          Ruby::Gbc::Joypad::LEFT,
          Ruby::Gbc::Joypad::UP,
          Ruby::Gbc::Joypad::DOWN,
          Ruby::Gbc::Joypad::A,
          Ruby::Gbc::Joypad::B,
          Ruby::Gbc::Joypad::SELECT,
          Ruby::Gbc::Joypad::START
        ]
      end

      it('is that button') { expect(keys.map { |held| described_class.buttons { |key| key == held } }).to eq(buttons) }
    end

    context 'when many keys are held' do
      let(:held) { %w[KEY_RIGHT KEY_UP KEY_X] }

      it 'is all of their buttons' do
        expect(described_class.buttons { |key| held.include?(key) })
          .to eq(Ruby::Gbc::Joypad::RIGHT | Ruby::Gbc::Joypad::UP | Ruby::Gbc::Joypad::A)
      end
    end

    # Our choice (plans/18-raylib-window-and-cli.md, decision 1).
    context 'when Left and Right are held together, with others' do
      let(:held) { %w[KEY_LEFT KEY_RIGHT KEY_UP KEY_X] }

      it 'has neither of the two, and keeps the others' do
        expect(described_class.buttons { |key| held.include?(key) })
          .to eq(Ruby::Gbc::Joypad::UP | Ruby::Gbc::Joypad::A)
      end
    end

    context 'when Up and Down are held together, with others' do
      let(:held) { %w[KEY_UP KEY_DOWN KEY_LEFT KEY_ENTER] }

      it 'has neither of the two, and keeps the others' do
        expect(described_class.buttons { |key| held.include?(key) })
          .to eq(Ruby::Gbc::Joypad::LEFT | Ruby::Gbc::Joypad::START)
      end
    end
  end
end

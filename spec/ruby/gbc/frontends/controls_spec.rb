# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/controls'

RSpec.describe Ruby::Gbc::Frontends::Controls do
  describe '#buttons' do
    subject(:controls) { described_class.new({ keyboard => keys, gamepad => gamepad_buttons }) }

    let(:keyboard) { double('a keyboard') } # rubocop:disable RSpec/VerifiedDoubles
    let(:gamepad) { double('a gamepad') } # rubocop:disable RSpec/VerifiedDoubles
    let(:keys) do
      { a: %w[x], b: %w[z], select: %w[s], start: %w[e], up: %w[up], down: %w[down], left: %w[left], right: %w[right] }
    end
    let(:gamepad_buttons) do
      { a: %w[1 2], b: %w[3], select: [], start: [], up: %w[4], down: %w[5], left: %w[6], right: %w[7] }
    end

    before do
      allow(keyboard).to receive(:held?) { |name| keys_held.include?(name) }
      allow(gamepad).to receive(:held?) { |name| gamepad_buttons_held.include?(name) }
    end

    context 'when nothing is held' do
      let(:keys_held) { [] }
      let(:gamepad_buttons_held) { [] }

      it { expect(controls.buttons).to eq(0) }
    end

    context 'when the key of an action is held' do
      let(:keys_held) { %w[e] }
      let(:gamepad_buttons_held) { [] }

      it { expect(controls.buttons).to eq(Ruby::Gbc::Joypad::START) }
    end

    context 'when the second button that the gamepad has for an action is held' do
      let(:keys_held) { [] }
      let(:gamepad_buttons_held) { %w[2] }

      it { expect(controls.buttons).to eq(Ruby::Gbc::Joypad::A) }
    end

    context 'when both devices hold the same action' do
      let(:keys_held) { %w[x] }
      let(:gamepad_buttons_held) { %w[1 2] }

      it('counts once') { expect(controls.buttons).to eq(Ruby::Gbc::Joypad::A) }
    end

    context 'when each device holds another action' do
      let(:keys_held) { %w[up s] }
      let(:gamepad_buttons_held) { %w[3 7] }

      it 'has them all' do
        expect(controls.buttons).to eq(
          Ruby::Gbc::Joypad::UP | Ruby::Gbc::Joypad::SELECT | Ruby::Gbc::Joypad::B | Ruby::Gbc::Joypad::RIGHT
        )
      end
    end

    # Our choice (plans/18-raylib-window-and-cli.md, decision 1).
    context 'when one device holds Left and the other Right, with others' do
      let(:keys_held) { %w[left up] }
      let(:gamepad_buttons_held) { %w[7 1] }

      it 'has neither of the two, and keeps the others' do
        expect(controls.buttons).to eq(Ruby::Gbc::Joypad::UP | Ruby::Gbc::Joypad::A)
      end
    end

    context 'when Up and Down are held, with others' do
      let(:keys_held) { %w[up down left] }
      let(:gamepad_buttons_held) { [] }

      it('has neither of the two, and keeps the others') { expect(controls.buttons).to eq(Ruby::Gbc::Joypad::LEFT) }
    end
  end

  describe '#asked?' do
    subject(:controls) { described_class.new({ keyboard => { pause: %w[p] }, gamepad => { pause: %w[1 2] } }) }

    let(:keyboard) { double('a keyboard') } # rubocop:disable RSpec/VerifiedDoubles
    let(:gamepad) { double('a gamepad') } # rubocop:disable RSpec/VerifiedDoubles

    before do
      allow(keyboard).to receive(:pressed?) { |name| keys_pressed.include?(name) }
      allow(gamepad).to receive(:pressed?) { |name| gamepad_buttons_pressed.include?(name) }
    end

    context 'when none of its inputs was pressed' do
      let(:keys_pressed) { %w[m] }
      let(:gamepad_buttons_pressed) { [] }

      it { expect(controls).not_to be_asked(:pause) }
    end

    context 'when its key was pressed' do
      let(:keys_pressed) { %w[p] }
      let(:gamepad_buttons_pressed) { [] }

      it { expect(controls).to be_asked(:pause) }
    end

    context 'when one of its gamepad buttons was pressed' do
      let(:keys_pressed) { [] }
      let(:gamepad_buttons_pressed) { %w[2] }

      it { expect(controls).to be_asked(:pause) }
    end

    context 'when two of its inputs were pressed' do
      let(:keys_pressed) { %w[p] }
      let(:gamepad_buttons_pressed) { %w[1 2] }

      it 'is asked, and no input goes without a look', :aggregate_failures do
        expect(controls).to be_asked(:pause)
        expect(keyboard).to have_received(:pressed?).with('p')
        expect(gamepad).to have_received(:pressed?).with('1')
        expect(gamepad).to have_received(:pressed?).with('2')
      end
    end
  end
end

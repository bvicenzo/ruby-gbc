# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/screens'

RSpec.describe Ruby::Gbc::Frontends::Screens::ButtonPresses do
  describe '#pressed' do
    subject(:presses) { described_class.new }

    context 'when a button stays held' do
      it 'is pressed only in the first frame' do
        expect(Array.new(60) { presses.pressed(Ruby::Gbc::Joypad::A) }).to eq([Ruby::Gbc::Joypad::A, *[0] * 59])
      end
    end

    context 'when a button is held again' do
      it 'is pressed again' do
        held = [Ruby::Gbc::Joypad::A, 0, Ruby::Gbc::Joypad::A]

        expect(held.map { |buttons| presses.pressed(buttons) }).to eq(held)
      end
    end

    context 'when a direction stays held' do
      it 'is pressed again after 20 frames, and then every 6' do
        frames = Array.new(40) { presses.pressed(Ruby::Gbc::Joypad::DOWN) }

        expect(frames.each_index.select { |frame| frames[frame].positive? }).to eq([0, 20, 26, 32, 38])
      end
    end

    context 'when a button is held while another already is' do
      it 'presses only the new one' do
        presses.pressed(Ruby::Gbc::Joypad::START)

        expect(presses.pressed(Ruby::Gbc::Joypad::START | Ruby::Gbc::Joypad::UP)).to eq(Ruby::Gbc::Joypad::UP)
      end
    end
  end
end

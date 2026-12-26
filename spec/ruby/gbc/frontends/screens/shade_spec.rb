# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/screens'

RSpec.describe Ruby::Gbc::Frontends::Screens::Shade do
  describe '.darken' do
    it 'halves the red, the green and the blue of each pixel, and nothing goes from one to another' do
      picture = [0x7FFF, 0b00001_00001_00001, 0b10000_00000_00010, 0]

      expect(described_class.darken(picture)).to eq([0b01111_01111_01111, 0, 0b01000_00000_00001, 0])
    end

    it 'leaves the picture that it was given as it was' do
      picture = [0x7FFF]
      described_class.darken(picture)

      expect(picture).to eq([0x7FFF])
    end
  end
end

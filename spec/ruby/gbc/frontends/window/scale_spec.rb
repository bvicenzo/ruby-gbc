# frozen_string_literal: true

require 'ruby/gbc/frontends/window'

RSpec.describe Ruby::Gbc::Frontends::Window::Scale do
  describe '.fitting' do
    context 'when raylib does not know the width of the monitor' do
      it('is the one wanted') { expect(described_class.fitting(4, width: 0, height: 1080)).to eq(4) }
    end

    context 'when raylib does not know the height of the monitor' do
      it('is the one wanted') { expect(described_class.fitting(4, width: 1920, height: 0)).to eq(4) }
    end

    context 'when the monitor is smaller than the picture itself' do
      it { expect(described_class.fitting(4, width: 100, height: 100)).to eq(1) }
    end

    context 'when the monitor is too low for the scale wanted, by one line' do
      it('is the one before') { expect(described_class.fitting(4, width: 1920, height: 575)).to eq(3) }
    end

    context 'when the monitor is too narrow for the scale wanted, by one column' do
      it('is the one before') { expect(described_class.fitting(4, width: 639, height: 1080)).to eq(3) }
    end

    context 'when the window has just the size of the monitor' do
      it { expect(described_class.fitting(4, width: 640, height: 576)).to eq(4) }
    end

    context 'when the monitor has room for more' do
      it('is the one wanted') { expect(described_class.fitting(4, width: 1920, height: 1080)).to eq(4) }
    end
  end
end

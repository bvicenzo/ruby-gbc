# frozen_string_literal: true

require 'ruby/gbc/frontends/window'

RSpec.describe Ruby::Gbc::Frontends::Window::Fit do
  describe '.place' do
    context 'when the window has the shape of the picture' do
      it 'fills it, however it fits', :aggregate_failures do
        filled = { left: 0, top: 0, width: 640, height: 576 }

        expect(described_class.place('largest', width: 640, height: 576)).to have_attributes(filled)
        expect(described_class.place('whole', width: 640, height: 576)).to have_attributes(filled)
        expect(described_class.place('stretch', width: 640, height: 576)).to have_attributes(filled)
      end
    end

    # 1080 / 144 is 7.5.
    context 'when it is as large as it can be, in a monitor that is wider' do
      it 'fills the height, in the middle' do
        expect(described_class.place('largest', width: 1920, height: 1080))
          .to have_attributes(left: 360, top: 0, width: 1200, height: 1080)
      end
    end

    context 'when it is as large as it can be, in a monitor that is taller' do
      it 'fills the width, in the middle' do
        expect(described_class.place('largest', width: 1080, height: 1920))
          .to have_attributes(left: 0, top: 474, width: 1080, height: 972)
      end
    end

    context 'when all the pixels have the same size' do
      it 'is as large as that lets it' do
        expect(described_class.place('whole', width: 1920, height: 1080))
          .to have_attributes(left: 400, top: 36, width: 1120, height: 1008)
      end
    end

    context 'when all the pixels have the same size, in a window that is smaller than the picture' do
      it 'has the size of the console, and its middle in that of the window' do
        expect(described_class.place('whole', width: 100, height: 100))
          .to have_attributes(left: -30, top: -22, width: 160, height: 144)
      end
    end

    context 'when it is stretched' do
      it 'fills the window' do
        expect(described_class.place('stretch', width: 1920, height: 1080))
          .to have_attributes(left: 0, top: 0, width: 1920, height: 1080)
      end
    end
  end
end

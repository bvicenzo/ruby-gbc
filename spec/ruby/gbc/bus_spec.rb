# frozen_string_literal: true

# A machine cycle is 4 dots in normal speed: https://gbdev.io/pandocs/Rendering.html
RSpec.describe Ruby::Gbc::Bus do
  describe '#elapsed_dots' do
    subject(:bus) { described_class.new }

    it('starts at zero') { expect(bus.elapsed_dots).to eq(0) }
  end

  describe '#idle' do
    subject(:bus) { described_class.new }

    it('lets one machine cycle pass') { expect { bus.idle }.to change(bus, :elapsed_dots).by(4) }

    it('creates no object') { expect { bus.idle }.to allocate_nothing }
  end
end

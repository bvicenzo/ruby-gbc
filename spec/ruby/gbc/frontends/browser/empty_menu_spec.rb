# frozen_string_literal: true

require 'ruby/gbc'
require 'ruby/gbc/frontends/browser'

RSpec.describe Ruby::Gbc::Frontends::Browser::EmptyMenu do
  describe '#choice' do
    subject(:menu) { described_class.new('roms') }

    it('has nothing to choose') { expect(menu.choice(Ruby::Gbc::Joypad::A)).to be_nil }
  end

  describe '#picture' do
    subject(:menu) { described_class.new('roms') }

    it 'says so' do
      expect(WrittenText.rows_of(menu.picture)).to include(
        15 => '              NO GAMES IN',
        17 => '                  ROMS'
      )
    end
  end
end

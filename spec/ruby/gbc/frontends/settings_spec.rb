# frozen_string_literal: true

require 'ruby/gbc/command_line'
require 'ruby/gbc/frontends/settings'

RSpec.describe Ruby::Gbc::Frontends::Settings do
  describe '.screens' do
    let(:preferences) { instance_double(Ruby::Gbc::CommandLine::Preferences) }

    it 'opens a new screen for each entry', :aggregate_failures do
      screens = described_class.screens(preferences:, window: nil, presses: nil)

      expect(screens.fetch(:settings).call).to be_a(described_class::Panel)
      expect(screens.fetch(:controls).call).to be_a(described_class::Controls)
    end
  end
end

# frozen_string_literal: true

RSpec.describe Ruby::Gbc do
  describe '::VERSION' do
    it 'is a semantic version number' do
      expect(described_class::VERSION).to match(/\A\d+\.\d+\.\d+\z/)
    end
  end
end

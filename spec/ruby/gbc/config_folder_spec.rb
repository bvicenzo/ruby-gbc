# frozen_string_literal: true

require 'ruby/gbc/config_folder'

RSpec.describe Ruby::Gbc::ConfigFolder do
  # https://specifications.freedesktop.org/basedir/latest/
  describe '#path_of' do
    subject(:config_folder) { described_class.new(environment) }

    context 'when XDG_CONFIG_HOME is not there' do
      let(:environment) { {} }

      before { allow(Dir).to receive(:home).and_return('/home/ana') }

      it { expect(config_folder.path_of('config.yml')).to eq('/home/ana/.config/ruby-gbc/config.yml') }
    end

    context 'when XDG_CONFIG_HOME is an absolute path' do
      let(:environment) { { 'XDG_CONFIG_HOME' => '/configuration' } }

      it { expect(config_folder.path_of('config.yml')).to eq('/configuration/ruby-gbc/config.yml') }
    end
  end
end

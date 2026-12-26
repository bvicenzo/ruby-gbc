# frozen_string_literal: true

require 'ruby/gbc/config_folder'
require 'ruby/gbc/data_folder'

RSpec.describe Ruby::Gbc::UserFolder do
  # DataFolder says which variable and which place.
  # https://specifications.freedesktop.org/basedir/latest/
  describe '#path_of' do
    subject(:data_folder) { Ruby::Gbc::DataFolder.new(environment) }

    context 'when XDG_DATA_HOME is not there' do
      let(:environment) { {} }

      before { allow(Dir).to receive(:home).and_return('/home/ana') }

      it('is in the home folder') do
        expect(data_folder.path_of('saves', 'a.sav')).to eq('/home/ana/.local/share/ruby-gbc/saves/a.sav')
      end
    end

    context 'when XDG_DATA_HOME is empty' do
      let(:environment) { { 'XDG_DATA_HOME' => '' } }

      before { allow(Dir).to receive(:home).and_return('/home/ana') }

      it { expect(data_folder.path_of('a')).to eq('/home/ana/.local/share/ruby-gbc/a') }
    end

    context 'when XDG_DATA_HOME is a relative path, which the specification says to ignore' do
      let(:environment) { { 'XDG_DATA_HOME' => 'data' } }

      before { allow(Dir).to receive(:home).and_return('/home/ana') }

      it { expect(data_folder.path_of('a')).to eq('/home/ana/.local/share/ruby-gbc/a') }
    end

    context 'when XDG_DATA_HOME is an absolute path' do
      let(:environment) { { 'XDG_DATA_HOME' => '/data' } }

      it { expect(data_folder.path_of('a')).to eq('/data/ruby-gbc/a') }
    end
  end
end

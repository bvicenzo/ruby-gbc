# frozen_string_literal: true

require 'ruby/gbc/saves'

RSpec.describe Ruby::Gbc::Saves::Directory do
  describe '#path_for' do
    subject(:directory) { described_class.new(environment) }

    # https://specifications.freedesktop.org/basedir/latest/
    context 'when XDG_DATA_HOME is not there' do
      let(:environment) { {} }

      before { allow(Dir).to receive(:home).and_return('/home/ana') }

      it 'is in the home folder' do
        expect(directory.path_for('roms/The Game.gb')).to eq('/home/ana/.local/share/ruby-gbc/saves/The Game.sav')
      end
    end

    context 'when XDG_DATA_HOME is empty' do
      let(:environment) { { 'XDG_DATA_HOME' => '' } }

      before { allow(Dir).to receive(:home).and_return('/home/ana') }

      it { expect(directory.path_for('a.gb')).to eq('/home/ana/.local/share/ruby-gbc/saves/a.sav') }
    end

    context 'when XDG_DATA_HOME is a relative path, which the specification says to ignore' do
      let(:environment) { { 'XDG_DATA_HOME' => 'data' } }

      before { allow(Dir).to receive(:home).and_return('/home/ana') }

      it { expect(directory.path_for('a.gb')).to eq('/home/ana/.local/share/ruby-gbc/saves/a.sav') }
    end

    context 'when XDG_DATA_HOME is an absolute path' do
      let(:environment) { { 'XDG_DATA_HOME' => '/data' } }

      it { expect(directory.path_for('/any/folder/a.gbc')).to eq('/data/ruby-gbc/saves/a.sav') }
    end
  end
end

# frozen_string_literal: true

require 'fileutils'
require 'tmpdir'

RSpec.describe LocalRoms::Requirement do
  describe '#skip_reason' do
    subject(:requirement) { described_class.new(directory:) }

    let(:directory) { Dir.mktmpdir }

    before { File.binwrite(File.join(directory, 'pokemon-red.gb'), 'red') }

    after { FileUtils.remove_entry(directory) }

    context 'when a required dump is absent' do
      it 'names only that one and says what to do' do
        absent_dump_path = File.join(directory, 'pokemon-crystal.gbc')

        expect(requirement.skip_reason(['pokemon-red.gb', 'pokemon-crystal.gbc']))
          .to eq("Local ROMs absent (#{absent_dump_path}): place dumps of your own cartridges there, never committed")
      end
    end

    context 'when every required dump is present' do
      it { expect(requirement.skip_reason(['pokemon-red.gb'])).to be_nil }
    end
  end

  describe '#path_of' do
    subject(:requirement) { described_class.new(directory: '/roms') }

    it { expect(requirement.path_of('pokemon-red.gb')).to eq('/roms/pokemon-red.gb') }
  end
end

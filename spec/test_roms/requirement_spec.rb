# frozen_string_literal: true

require 'fileutils'
require 'tmpdir'

RSpec.describe TestRoms::Requirement do
  describe '#skip_reason' do
    subject(:requirement) { described_class.new(manifest:, directory:) }

    let(:manifest) { TestRoms::Manifest.new(packages: [cases, logs]) }
    let(:cases) { instance_double(TestRoms::ArchivePackage) }
    let(:logs) { instance_double(TestRoms::FilePackage) }
    let(:directory) { Dir.mktmpdir }
    let(:log_checksums) { TestRoms::Checksums.of('gameboy-doctor/1.zip' => 'first log') }

    before { allow(logs).to receive(:checksums_in).with(directory).and_return(log_checksums) }

    after { FileUtils.remove_entry(directory) }

    context 'when no file is required' do
      before { allow(cases).to receive(:checksums_in).and_return(nil) }

      it { expect(requirement.skip_reason([])).to be_nil }
    end

    context 'when no package lists a required file' do
      context 'but some package was never fetched' do
        before { allow(cases).to receive(:checksums_in).with(directory).and_return(nil) }

        it 'names the file, which that package may have, and the command that fetches it' do
          expect(requirement.skip_reason(['sm83/00.json']))
            .to eq('Test ROMs missing or damaged (sm83/00.json): run `bundle exec rake test_roms:fetch`')
        end
      end

      context 'and every package was fetched' do
        before do
          allow(cases)
            .to receive(:checksums_in).with(directory).and_return(TestRoms::Checksums.of('sm83/00.json' => 'first'))
        end

        it 'raises an UnknownFileError, because the path is a mistake' do
          expect { requirement.skip_reason(['sm83/0.json']) }
            .to raise_error(TestRoms::UnknownFileError, %r{sm83/0\.json})
        end
      end
    end

    context 'when a package lists every required file' do
      before do
        allow(cases)
          .to receive(:checksums_in).with(directory).and_return(TestRoms::Checksums.of('sm83/00.json' => 'first'))
        FileUtils.mkdir_p([File.join(directory, 'sm83'), File.join(directory, 'gameboy-doctor')])
        File.binwrite(File.join(directory, 'gameboy-doctor/1.zip'), 'first log')
      end

      context 'but one of them is damaged' do
        before { File.binwrite(File.join(directory, 'sm83/00.json'), 'fierst') }

        it 'names only that one' do
          expect(requirement.skip_reason(['gameboy-doctor/1.zip', 'sm83/00.json'])).to include('(sm83/00.json)')
        end
      end

      context 'and all of them are intact' do
        before { File.binwrite(File.join(directory, 'sm83/00.json'), 'first') }

        it { expect(requirement.skip_reason(['gameboy-doctor/1.zip', 'sm83/00.json'])).to be_nil }
      end
    end
  end

  describe '#path_of' do
    subject(:requirement) { described_class.new(manifest: TestRoms::Manifest.new(packages: []), directory: '/roms') }

    it { expect(requirement.path_of('blargg/06-ld r,r.gb')).to eq('/roms/blargg/06-ld r,r.gb') }
  end
end

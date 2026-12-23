# frozen_string_literal: true

require 'fileutils'
require 'tmpdir'
require_relative '../support/test_roms/tiny_archive'

RSpec.describe TestRoms::ArchivePackage do
  describe '#checksums_in' do
    subject(:package) do
      described_class.new(name: 'sm83', group: 'cpu_cases', folder: 'sm83/', archive_root: '', urls: [], digest:)
    end

    let(:checksums) { TestRoms::Checksums.of('sm83/00.json' => 'first') }
    let(:digest) { checksums.digest }
    let(:directory) { Dir.mktmpdir }

    after { FileUtils.remove_entry(directory) }

    context 'when the package was never fetched' do
      it { expect(package.checksums_in(directory)).to be_nil }
    end

    context 'when the package was fetched' do
      before { FileUtils.mkdir_p(File.join(directory, '.checksums')) }

      context 'but its list is not the one the manifest pins' do
        before { File.binwrite(File.join(directory, '.checksums/sm83.sha256'), "#{checksums}\n") }

        it { expect(package.checksums_in(directory)).to be_nil }
      end

      context 'and its list is the one the manifest pins' do
        before { File.binwrite(File.join(directory, '.checksums/sm83.sha256'), checksums.to_s) }

        it { expect(package.checksums_in(directory)).to eq(checksums) }
      end
    end
  end

  describe '#each_missing_file' do
    subject(:package) do
      described_class.new(
        name: 'sm83',
        group: 'cpu_cases',
        folder: 'sm83/',
        archive_root: 'sm83-f9c3021/v1/',
        urls: ['https://upstream.example/sm83.zip'],
        digest: checksums.digest
      )
    end

    let(:checksums) { TestRoms::Checksums.of('sm83/00.json' => 'first', 'sm83/01.json' => 'second') }
    let(:sources) { TestRoms::Sources.new(downloader:) }
    let(:downloader) { instance_double(TestRoms::Downloader) }
    let(:directory) { Dir.mktmpdir }

    before { FileUtils.mkdir_p([File.join(directory, 'sm83'), File.join(directory, '.checksums')]) }

    after { FileUtils.remove_entry(directory) }

    context 'when some file is missing or damaged' do
      before { File.binwrite(File.join(directory, 'sm83/00.json'), 'first') }

      context 'but the files of the archive are not the pinned ones' do
        let(:altered_archive) do
          TestRoms::TinyArchive.build('sm83-f9c3021/v1/00.json' => 'first', 'sm83-f9c3021/v1/01.json' => 'altered')
        end
        let(:altered_digest) do
          TestRoms::Checksums.of('sm83/00.json' => 'first', 'sm83/01.json' => 'altered').digest
        end

        before { allow(downloader).to receive(:get).and_return(altered_archive) }

        it 'gives no file and names the checksum it found', :aggregate_failures do
          given_paths = []

          expect { package.each_missing_file(directory, sources) { |path, _content| given_paths << path } }
            .to raise_error(TestRoms::FetchError, /#{altered_digest}/)
          expect(given_paths).to be_empty
        end
      end

      context 'and the files of the archive are the pinned ones' do
        let(:pinned_archive) do
          TestRoms::TinyArchive.build(
            'sm83-f9c3021/LICENSE' => 'MIT',
            'sm83-f9c3021/v1/00.json' => 'first',
            'sm83-f9c3021/v1/01.json' => 'second'
          )
        end

        before do
          allow(downloader).to receive(:get).with('https://upstream.example/sm83.zip').and_return(pinned_archive)
        end

        it 'gives the files that are not intact, and the list last' do
          expect { |receiver| package.each_missing_file(directory, sources, &receiver) }
            .to yield_successive_args(['sm83/01.json', 'second'], ['.checksums/sm83.sha256', checksums.to_s])
        end
      end
    end

    context 'when every file is intact' do
      before do
        allow(downloader).to receive(:get)
        File.binwrite(File.join(directory, 'sm83/00.json'), 'first')
        File.binwrite(File.join(directory, 'sm83/01.json'), 'second')
        File.binwrite(File.join(directory, '.checksums/sm83.sha256'), checksums.to_s)
      end

      it 'gives nothing and downloads nothing', :aggregate_failures do
        expect { |receiver| package.each_missing_file(directory, sources, &receiver) }.not_to yield_control
        expect(downloader).not_to have_received(:get)
      end
    end
  end
end

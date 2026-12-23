# frozen_string_literal: true

require 'digest'
require 'fileutils'
require 'tmpdir'

RSpec.describe TestRoms::FilePackage do
  describe '#checksums_in' do
    subject(:package) do
      described_class.new(name: 'gameboy-doctor', group: 'cpu_logs', folder: 'gameboy-doctor/', base_urls: [], files:)
    end

    let(:files) { { '1.zip' => Digest::SHA256.hexdigest('first log') } }

    it 'is the list of the manifest, whether the files were fetched or not' do
      expect(package.checksums_in('/nowhere')).to eq(TestRoms::Checksums.of('gameboy-doctor/1.zip' => 'first log'))
    end
  end

  describe '#each_missing_file' do
    subject(:package) do
      described_class.new(name: 'gameboy-doctor', group: 'cpu_logs', folder: 'gameboy-doctor/', base_urls:, files:)
    end

    let(:base_urls) { ['https://upstream.example/logs', 'https://fork.example/logs'] }
    let(:files) do
      { '1.zip' => Digest::SHA256.hexdigest('first log'), '2.zip' => Digest::SHA256.hexdigest('second log') }
    end
    let(:sources) { TestRoms::Sources.new(downloader:) }
    let(:downloader) { instance_double(TestRoms::Downloader) }
    let(:directory) { Dir.mktmpdir }

    before { FileUtils.mkdir_p(File.join(directory, 'gameboy-doctor')) }

    after { FileUtils.remove_entry(directory) }

    context 'when a file is missing or damaged' do
      before { File.binwrite(File.join(directory, 'gameboy-doctor/1.zip'), 'first log') }

      context 'but no source has the pinned one' do
        before { allow(downloader).to receive(:get).and_return('another log') }

        it 'raises a FetchError naming the file and the checksum it found' do
          found_checksum = Digest::SHA256.hexdigest('another log')

          expect { |receiver| package.each_missing_file(directory, sources, &receiver) }
            .to raise_error(TestRoms::FetchError, %r{gameboy-doctor/2\.zip.*#{found_checksum}}m)
        end
      end

      context 'and a source has the pinned one' do
        before do
          allow(downloader).to receive(:get).with('https://upstream.example/logs/2.zip').and_return('another log')
          allow(downloader).to receive(:get).with('https://fork.example/logs/2.zip').and_return('second log')
        end

        it 'gives that file only' do
          expect { |receiver| package.each_missing_file(directory, sources, &receiver) }
            .to yield_successive_args(['gameboy-doctor/2.zip', 'second log'])
        end
      end
    end

    context 'when every file is intact' do
      before do
        allow(downloader).to receive(:get)
        File.binwrite(File.join(directory, 'gameboy-doctor/1.zip'), 'first log')
        File.binwrite(File.join(directory, 'gameboy-doctor/2.zip'), 'second log')
      end

      it 'gives nothing and downloads nothing', :aggregate_failures do
        expect { |receiver| package.each_missing_file(directory, sources, &receiver) }.not_to yield_control
        expect(downloader).not_to have_received(:get)
      end
    end
  end
end

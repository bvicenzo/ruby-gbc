# frozen_string_literal: true

require 'digest'
require 'fileutils'
require 'tmpdir'

RSpec.describe TestRoms::Fetcher do
  describe '#fetch' do
    subject(:fetcher) { described_class.new(packages:, directory:, sources:) }

    let(:directory) { Dir.mktmpdir }
    let(:sources) { instance_double(TestRoms::Sources) }
    let(:logs) { instance_double(TestRoms::FilePackage, name: 'gameboy-doctor') }

    after { FileUtils.remove_entry(directory) }

    context 'when a package has nothing missing' do
      let(:packages) { [logs] }

      before { allow(logs).to receive(:each_missing_file).with(directory, sources) }

      it 'reports it up to date and writes nothing', :aggregate_failures do
        expect { |reporter| fetcher.fetch(&reporter) }.to yield_with_args('gameboy-doctor', :up_to_date)
        expect(Dir.children(directory)).to be_empty
      end
    end

    context 'when a package has files missing' do
      let(:packages) { [logs] }

      context 'but they cannot be fetched' do
        before { allow(logs).to receive(:each_missing_file).and_raise(TestRoms::FetchError, 'No source delivered it') }

        it 'raises the error, reports nothing and leaves no file behind', :aggregate_failures do
          expect { |reporter| expect { fetcher.fetch(&reporter) }.to raise_error(TestRoms::FetchError) }
            .not_to yield_control
          expect(Dir.children(directory)).to be_empty
        end
      end

      context 'but one of them cannot be written' do
        before do
          allow(logs).to receive(:each_missing_file).and_yield('gameboy-doctor/1.zip', 'first log')
          allow(File).to receive(:rename).and_raise(Errno::ENOSPC)
        end

        it 'raises the error and leaves no partial file behind', :aggregate_failures do
          expect { |reporter| expect { fetcher.fetch(&reporter) }.to raise_error(Errno::ENOSPC) }.not_to yield_control
          expect(Dir.children(File.join(directory, 'gameboy-doctor'))).to be_empty
        end
      end

      context 'and they are fetched' do
        before do
          FileUtils.mkdir_p(File.join(directory, 'gameboy-doctor'))
          File.binwrite(File.join(directory, 'gameboy-doctor/1.zip'), 'damaged log')
          allow(logs)
            .to receive(:each_missing_file)
            .with(directory, sources)
            .and_yield('gameboy-doctor/1.zip', "log\x00\xFF".b)
            .and_yield('gameboy-doctor/more/2.zip', 'second log')
        end

        it 'writes them, over damaged files and in new folders, and reports one download', :aggregate_failures do
          expect { |reporter| fetcher.fetch(&reporter) }.to yield_successive_args(['gameboy-doctor', :downloaded])
          expect(File.binread(File.join(directory, 'gameboy-doctor/1.zip'))).to eq("log\x00\xFF".b)
          expect(File.binread(File.join(directory, 'gameboy-doctor/more/2.zip'))).to eq('second log')
          expect(Dir.children(File.join(directory, 'gameboy-doctor'))).to contain_exactly('1.zip', 'more')
        end
      end
    end

    context 'when there are several packages' do
      let(:packages) { [logs, cases] }
      let(:cases) { instance_double(TestRoms::ArchivePackage, name: 'sm83') }

      before { allow(cases).to receive(:each_missing_file).and_yield('sm83/00.json', '[]') }

      context 'but the first one fails' do
        before { allow(logs).to receive(:each_missing_file).and_raise(TestRoms::FetchError) }

        it 'stops before the others', :aggregate_failures do
          expect { fetcher.fetch }.to raise_error(TestRoms::FetchError)
          expect(cases).not_to have_received(:each_missing_file)
        end
      end

      context 'and none fails' do
        before { allow(logs).to receive(:each_missing_file) }

        it 'reports each one with its own outcome, in order' do
          expect { |reporter| fetcher.fetch(&reporter) }
            .to yield_successive_args(['gameboy-doctor', :up_to_date], ['sm83', :downloaded])
        end
      end
    end
  end
end

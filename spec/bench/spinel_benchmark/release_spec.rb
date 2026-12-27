# frozen_string_literal: true

require 'digest'
require 'fileutils'
require 'tmpdir'

require_relative '../../../bench/spinel_benchmark'
require_relative '../../support/tiny_spinel'

RSpec.describe SpinelBenchmark::Release do
  describe '#build' do
    subject(:release) { described_class.new(directory:, sha256:, downloader:) }

    let(:directory) { Dir.mktmpdir }
    let(:folder) { File.join(directory, described_class::NAME) }
    let(:compiler) { File.join(folder, 'bin/spinel') }
    let(:downloader) { instance_double(TestRoms::Downloader) }

    after { FileUtils.remove_entry(directory) }

    context 'when the release is already built' do
      let(:archive) { TinySpinel.archive(described_class::NAME, recipe: 'mkdir bin && touch bin/spinel') }
      let(:sha256) { Digest::SHA256.hexdigest(archive) }

      before do
        allow(downloader).to receive(:get).and_return(archive)
        described_class.new(directory:, sha256:, downloader:).build
      end

      it 'gives its compiler, and downloads nothing more', :aggregate_failures do
        expect(release.build).to eq(compiler)
        expect(downloader).to have_received(:get).once
      end
    end

    context 'when the release is not built' do
      context 'but the archive does not arrive' do
        let(:sha256) { 'any' }

        before { allow(downloader).to receive(:get).and_raise(TestRoms::DownloadError, 'answered 404') }

        it 'raises an error with the reason' do
          expect { release.build }
            .to raise_error(BenchmarkTools::Error, "Spinel did not arrive from #{described_class::URL}: answered 404")
        end
      end

      context 'and the archive arrives' do
        context 'but it is not the one that we know' do
          let(:sha256) { Digest::SHA256.hexdigest('the one that we know') }

          before do
            allow(downloader)
              .to receive(:get).and_return(TinySpinel.archive(described_class::NAME, recipe: 'touch built'))
          end

          it 'raises an error, and unpacks nothing', :aggregate_failures do
            expect { release.build }.to raise_error(BenchmarkTools::Error, /\Athe archive of Spinel is not the one/)
            expect(Dir).to be_empty(directory)
          end
        end

        context 'and it is the one that we know' do
          context 'but it does not unpack' do
            let(:sha256) { Digest::SHA256.hexdigest('no archive') }

            before { allow(downloader).to receive(:get).and_return('no archive') }

            it 'raises an error that says where the words of the program are', :aggregate_failures do
              log = File.join(directory, 'build.log')

              expect { release.build }.to raise_error(BenchmarkTools::Error, "tar failed, and #{log} says why")
              expect(File.read(log)).to include('tar: ')
            end
          end

          context 'and it unpacks' do
            context 'but the build fails' do
              let(:archive) do
                TinySpinel.archive(described_class::NAME, recipe: 'mkdir bin && touch bin/spinel && exit 1')
              end
              let(:sha256) { Digest::SHA256.hexdigest(archive) }

              before { allow(downloader).to receive(:get).and_return(archive) }

              it 'raises an error, and does not count as built', :aggregate_failures do
                expect { release.build }.to raise_error(BenchmarkTools::Error, /\Amake failed/)
                expect(release).not_to be_built
              end
            end

            context 'and the build works' do
              context 'and an earlier one stopped halfway' do
                let(:archive) { TinySpinel.archive(described_class::NAME, recipe: 'mkdir bin && touch bin/spinel') }
                let(:sha256) { Digest::SHA256.hexdigest(archive) }

                before do
                  allow(downloader).to receive(:get).and_return(archive)
                  FileUtils.mkdir_p(File.join(folder, 'bin'))
                end

                it 'starts over' do
                  expect(release.build).to eq(compiler)
                end
              end

              context 'and nothing was there' do
                let(:archive) do
                  TinySpinel
                    .archive(described_class::NAME, recipe: 'mkdir bin && echo $$GIT_CEILING_DIRECTORIES > bin/spinel')
                end
                let(:sha256) { Digest::SHA256.hexdigest(archive) }

                before { allow(downloader).to receive(:get).and_return(archive) }

                it 'gives the compiler, and git does not look for a commit outside its folder', :aggregate_failures do
                  expect(File.read(release.build)).to eq("#{directory}\n")
                  expect(release).to be_built
                end
              end
            end
          end
        end
      end
    end
  end
end

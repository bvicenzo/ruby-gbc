# frozen_string_literal: true

require_relative '../support/canned_http_server'

RSpec.describe TestRoms::Downloader do
  describe '#get' do
    subject(:downloader) { described_class.new }

    let(:server) { CannedHttpServer.new }

    after { server.stop }

    context 'when the server cannot be reached' do
      let(:unused_port) { TCPServer.open('127.0.0.1', 0) { |socket| socket.local_address.ip_port } }

      it { expect { downloader.get("http://127.0.0.1:#{unused_port}/") }.to raise_error(TestRoms::DownloadError) }
    end

    context 'when the server answers' do
      context 'but the answer is not valid HTTP' do
        before { server.answer_raw('/cases.zip', "nonsense\r\n\r\n") }

        it { expect { downloader.get(server.url('/cases.zip')) }.to raise_error(TestRoms::DownloadError, /nonsense/) }
      end

      context 'but it does not have the file' do
        it { expect { downloader.get(server.url('/none.zip')) }.to raise_error(TestRoms::DownloadError, /404/) }
      end

      context 'and it redirects the request' do
        context 'but it does not say where to' do
          before { server.answer_redirect('/release.zip') }

          it { expect { downloader.get(server.url('/release.zip')) }.to raise_error(TestRoms::DownloadError, /302/) }
        end

        context 'but more times than allowed' do
          before { server.answer_file_after_redirects('/release.zip', 'archive', redirects: 6) }

          it 'gives up' do
            expect { downloader.get(server.url('/release.zip')) }
              .to raise_error(TestRoms::DownloadError, /more than 5 redirects/)
          end
        end

        context 'and to a location relative to the first one' do
          before do
            server.answer_redirect('/release.zip', location: '/assets/release.zip')
            server.answer_file('/assets/release.zip', 'archive')
          end

          it { expect(downloader.get(server.url('/release.zip'))).to eq('archive') }
        end

        context 'and as many times as allowed' do
          before { server.answer_file_after_redirects('/release.zip', 'archive', redirects: 5) }

          it { expect(downloader.get(server.url('/release.zip'))).to eq('archive') }
        end
      end

      context 'and it has the file' do
        context 'but the connection closes before the whole file arrives' do
          before { server.answer_file('/cases.zip', 'archive', announced_size: 100) }

          it 'says that the file ended early' do
            expect { downloader.get(server.url('/cases.zip')) }.to raise_error(TestRoms::DownloadError, /end of file/)
          end
        end

        context 'and the whole file arrives' do
          before do
            allow(Net::HTTP).to receive(:start).and_call_original
            server.answer_file('/cases.zip', "PK\x00\xFF".b)
          end

          it 'gives its bytes, having set limits to the wait', :aggregate_failures do
            expect(downloader.get(server.url('/cases.zip'))).to eq("PK\x00\xFF".b)
            expect(Net::HTTP)
              .to have_received(:start)
              .with(anything, anything, hash_including(use_ssl: false, open_timeout: 10, read_timeout: 60))
          end
        end
      end
    end
  end
end

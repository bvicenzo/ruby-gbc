# frozen_string_literal: true

RSpec.describe TestRoms::Sources do
  describe '#deliver' do
    subject(:sources) { described_class.new(downloader:) }

    let(:downloader) { instance_double(TestRoms::Downloader) }
    let(:urls) { ['https://upstream.example/1.zip', 'https://fork.example/1.zip'] }
    let(:accept_log) do
      ->(content) { { 'log' => 'accepted log' }.fetch(content) { raise TestRoms::InvalidContentError, 'wrong checksum' } }
    end

    context 'when no source delivers content that is accepted' do
      before do
        allow(downloader).to receive(:get).with(urls.first).and_raise(TestRoms::DownloadError, 'answered 404')
        allow(downloader).to receive(:get).with(urls.last).and_return('page')
      end

      it 'raises a FetchError with the name and the failure of every source' do
        every_failure = <<~MESSAGE.chomp
          No source delivered gameboy-doctor/1.zip:
            https://upstream.example/1.zip: answered 404
            https://fork.example/1.zip: wrong checksum
        MESSAGE

        expect { sources.deliver('gameboy-doctor/1.zip', urls, &accept_log) }
          .to raise_error(TestRoms::FetchError, every_failure)
      end
    end

    context 'when only a later source delivers content that is accepted' do
      before { allow(downloader).to receive(:get).with(urls.last).and_return('log') }

      context 'and the first one cannot be downloaded from' do
        before { allow(downloader).to receive(:get).with(urls.first).and_raise(TestRoms::DownloadError, 'refused') }

        it { expect(sources.deliver('gameboy-doctor/1.zip', urls, &accept_log)).to eq('accepted log') }
      end

      context 'and the content of the first one is refused' do
        before { allow(downloader).to receive(:get).with(urls.first).and_return('page') }

        it { expect(sources.deliver('gameboy-doctor/1.zip', urls, &accept_log)).to eq('accepted log') }
      end
    end

    context 'when the first source delivers content that is accepted' do
      before { allow(downloader).to receive(:get).with(urls.first).and_return('log') }

      it 'gives what the block made of it, without asking the others', :aggregate_failures do
        expect(sources.deliver('gameboy-doctor/1.zip', urls, &accept_log)).to eq('accepted log')
        expect(downloader).to have_received(:get).once
      end
    end
  end
end

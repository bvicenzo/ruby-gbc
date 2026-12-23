# frozen_string_literal: true

require 'digest'
require 'fileutils'
require 'tmpdir'

RSpec.describe TestRoms::Checksums do
  describe '.parse' do
    context 'when a line is not a checksum and a path' do
      let(:list) { "#{Digest::SHA256.hexdigest('tetris')}  blargg/tetris.gb\nnot a checksum  blargg/other.gb\n" }

      it 'raises a MalformedListError quoting the line' do
        expect { described_class.parse(list) }
          .to raise_error(TestRoms::MalformedListError, /not a checksum  blargg/)
      end
    end

    context 'when every line is a checksum and a path' do
      let(:list) { "#{Digest::SHA256.hexdigest('loads')}  blargg/06-ld r,r.gb\n" }

      it 'lists the path, spaces included' do
        expect(described_class.parse(list)).to eq(described_class.of('blargg/06-ld r,r.gb' => 'loads'))
      end
    end
  end

  describe '#to_s' do
    subject(:checksums) { described_class.of('sm83/01.json' => 'second', 'sm83/00.json' => 'first') }

    let(:list_sorted_by_path) do
      <<~LIST
        #{Digest::SHA256.hexdigest('first')}  sm83/00.json
        #{Digest::SHA256.hexdigest('second')}  sm83/01.json
      LIST
    end

    it { expect(checksums.to_s).to eq(list_sorted_by_path) }
  end

  describe '#digest' do
    subject(:checksums) { described_class.of('sm83/00.json' => 'first', 'sm83/01.json' => 'second') }

    context 'when the same files come in another order' do
      let(:reordered_checksums) { described_class.of('sm83/01.json' => 'second', 'sm83/00.json' => 'first') }

      it 'is the same SHA-256, that of the list', :aggregate_failures do
        expect(checksums.digest).to eq(Digest::SHA256.hexdigest(checksums.to_s))
        expect(reordered_checksums.digest).to eq(checksums.digest)
      end
    end

    context 'when a byte of a file differs' do
      let(:altered_checksums) { described_class.of('sm83/00.json' => 'first', 'sm83/01.json' => 'secone') }

      it { expect(altered_checksums.digest).not_to eq(checksums.digest) }
    end

    context 'when a file has another path' do
      let(:renamed_checksums) { described_class.of('sm83/00.json' => 'first', 'sm83/02.json' => 'second') }

      it { expect(renamed_checksums.digest).not_to eq(checksums.digest) }
    end
  end

  describe '#listed?' do
    subject(:checksums) { described_class.of('sm83/00.json' => 'first') }

    context 'when no file has the path' do
      it { expect(checksums).not_to be_listed('sm83/0.json') }
    end

    context 'when a file has the path' do
      it { expect(checksums).to be_listed('sm83/00.json') }
    end
  end

  describe '#damaged_paths' do
    subject(:checksums) { described_class.of('sm83/00.json' => 'first', 'sm83/01.json' => 'second') }

    let(:directory) { Dir.mktmpdir }

    before { FileUtils.mkdir_p(File.join(directory, 'sm83')) }

    after { FileUtils.remove_entry(directory) }

    context 'when a file is missing' do
      before { File.binwrite(File.join(directory, 'sm83/00.json'), 'first') }

      it { expect(checksums.damaged_paths(directory)).to eq(['sm83/01.json']) }
    end

    context 'when there is a directory in the place of a file' do
      before do
        File.binwrite(File.join(directory, 'sm83/00.json'), 'first')
        FileUtils.mkdir_p(File.join(directory, 'sm83/01.json'))
      end

      it { expect(checksums.damaged_paths(directory)).to eq(['sm83/01.json']) }
    end

    context 'when a byte of a file changed' do
      before do
        File.binwrite(File.join(directory, 'sm83/00.json'), 'fierst')
        File.binwrite(File.join(directory, 'sm83/01.json'), 'second')
      end

      it 'names the file and leaves it as it is', :aggregate_failures do
        expect(checksums.damaged_paths(directory)).to eq(['sm83/00.json'])
        expect(File.binread(File.join(directory, 'sm83/00.json'))).to eq('fierst')
      end
    end

    context 'when every file is intact' do
      before do
        File.binwrite(File.join(directory, 'sm83/00.json'), 'first')
        File.binwrite(File.join(directory, 'sm83/01.json'), 'second')
      end

      it { expect(checksums.damaged_paths(directory)).to be_empty }
    end
  end

  describe '#intact?' do
    subject(:checksums) { described_class.of('sm83/00.json' => 'first', 'sm83/01.json' => 'second') }

    let(:directory) { Dir.mktmpdir }

    before { FileUtils.mkdir_p(File.join(directory, 'sm83')) }

    after { FileUtils.remove_entry(directory) }

    context 'when the file is damaged' do
      before { File.binwrite(File.join(directory, 'sm83/00.json'), 'fierst') }

      it { expect(checksums).not_to be_intact('sm83/00.json', directory) }
    end

    context 'when the file is intact' do
      before { File.binwrite(File.join(directory, 'sm83/00.json'), 'first') }

      it 'is intact, whatever happened to the other files' do
        expect(checksums).to be_intact('sm83/00.json', directory)
      end
    end
  end
end

# frozen_string_literal: true

require 'tempfile'

RSpec.describe TestRoms::Manifest do
  describe '.load' do
    let(:manifest_file) { Tempfile.create('manifest').tap { |file| file.write(document) && file.close } }

    after { File.delete(manifest_file.path) }

    context 'when a package has a kind that does not exist' do
      let(:document) { "packages:\n  - { name: sm83, kind: tarball, group: cpu_cases, folder: sm83/ }\n" }

      it { expect { described_class.load(manifest_file.path) }.to raise_error(KeyError, /tarball/) }
    end

    context 'when two packages have the same name' do
      let(:document) do
        <<~YAML
          packages:
            - { name: logs, kind: files, group: cpu_logs, folder: first/, base_urls: [], files: {} }
            - { name: logs, kind: files, group: cpu_logs, folder: second/, base_urls: [], files: {} }
        YAML
      end

      it 'raises a DuplicatePackageError, because they would share a list' do
        expect { described_class.load(manifest_file.path) }.to raise_error(TestRoms::DuplicatePackageError, /logs/)
      end
    end

    context 'when two packages have the same folder' do
      let(:document) do
        <<~YAML
          packages:
            - { name: logs, kind: files, group: cpu_logs, folder: shared/, base_urls: [], files: {} }
            - { name: cases, kind: files, group: cpu_cases, folder: shared/, base_urls: [], files: {} }
        YAML
      end

      it 'raises a DuplicatePackageError, because they could overwrite each other' do
        expect { described_class.load(manifest_file.path) }.to raise_error(TestRoms::DuplicatePackageError, %r{shared/})
      end
    end

    context 'when every package is distinct' do
      let(:document) do
        <<~YAML
          packages:
            - name: sm83
              kind: archive
              group: cpu_cases
              folder: sm83/
              archive_root: sm83-f9c3021/v1/
              urls: ['https://upstream.example/sm83.zip']
              digest: 0a1b
            - name: gameboy-doctor
              kind: files
              group: cpu_logs
              folder: gameboy-doctor/
              base_urls: ['https://upstream.example/logs']
              files: { 1.zip: 2c3d }
        YAML
      end
      let(:cases) do
        TestRoms::ArchivePackage.new(
          name: 'sm83',
          group: 'cpu_cases',
          folder: 'sm83/',
          archive_root: 'sm83-f9c3021/v1/',
          urls: ['https://upstream.example/sm83.zip'],
          digest: '0a1b'
        )
      end
      let(:logs) do
        TestRoms::FilePackage.new(
          name: 'gameboy-doctor',
          group: 'cpu_logs',
          folder: 'gameboy-doctor/',
          base_urls: ['https://upstream.example/logs'],
          files: { '1.zip' => '2c3d' }
        )
      end

      it { expect(described_class.load(manifest_file.path).packages).to eq([cases, logs]) }
    end
  end

  describe '#packages_in' do
    subject(:manifest) { described_class.new(packages: [cases, logs]) }

    let(:cases) { instance_double(TestRoms::ArchivePackage, group: 'cpu_cases') }
    let(:logs) { instance_double(TestRoms::FilePackage, group: 'cpu_logs') }

    context 'when no group is given' do
      it { expect(manifest.packages_in(nil)).to eq([cases, logs]) }
    end

    context 'when a group is given' do
      context 'but no package is in it' do
        it 'raises an UnknownGroupError with the groups there are' do
          expect { manifest.packages_in('cpu_case') }
            .to raise_error(TestRoms::UnknownGroupError, /cpu_case .*cpu_cases, cpu_logs/)
        end
      end

      context 'and some package is in it' do
        it { expect(manifest.packages_in('cpu_logs')).to eq([logs]) }
      end
    end
  end
end

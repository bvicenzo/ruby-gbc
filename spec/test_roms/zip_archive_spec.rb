# frozen_string_literal: true

require_relative '../support/test_roms/tiny_archive'

RSpec.describe TestRoms::ZipArchive do
  describe '#files' do
    context 'when the content is empty' do
      subject(:archive) { described_class.new('') }

      it { expect { archive.files }.to raise_error(TestRoms::InvalidContentError, /not a ZIP archive/) }
    end

    context 'when the content is not a ZIP archive' do
      subject(:archive) { described_class.new('<html>Too many requests</html>') }

      it { expect { archive.files }.to raise_error(TestRoms::InvalidContentError, /not a ZIP archive/) }
    end

    context 'when the content is a ZIP archive' do
      context 'but the compressed bytes of a file are damaged' do
        subject(:archive) { described_class.new(damaged_content) }

        let(:compressible_file) { 'every instruction of the SM83, ' * 100 }
        let(:damaged_content) do
          TestRoms::TinyArchive
            .build('cpu.gb' => compressible_file)
            .tap { |content| content[content.bytesize / 3, 12] = "\xFF".b * 12 }
        end

        it { expect { archive.files }.to raise_error(TestRoms::InvalidContentError) }
      end

      context 'but the name of a file has a null byte' do
        subject(:archive) { described_class.new(TestRoms::TinyArchive.build("evil\0.gb" => 'evil')) }

        it { expect { archive.files }.to raise_error(TestRoms::InvalidContentError, /null byte/) }
      end

      context 'but a file would land outside the destination folder' do
        context 'and its path climbs out of it' do
          subject(:archive) { described_class.new(TestRoms::TinyArchive.build('blargg/../../evil.gb' => 'evil')) }

          it { expect { archive.files }.to raise_error(TestRoms::InvalidContentError, %r{blargg/\.\./\.\./evil\.gb}) }
        end

        context 'and its path is absolute' do
          subject(:archive) { described_class.new(TestRoms::TinyArchive.build('_evil.gb' => 'evil').tr('_', '/')) }

          it { expect { archive.files }.to raise_error(TestRoms::InvalidContentError, %r{/evil\.gb}) }
        end

        context 'and it climbs out from the root that was asked for' do
          subject(:archive) do
            described_class.new(TestRoms::TinyArchive.build('sm83/v1/../../evil.json' => 'evil'), root: 'sm83/v1/')
          end

          it { expect { archive.files }.to raise_error(TestRoms::InvalidContentError, /evil\.json/) }
        end
      end

      context 'and every file stays inside the destination folder' do
        context 'and no root is asked for' do
          subject(:archive) { described_class.new(content) }

          let(:content) do
            TestRoms::TinyArchive
              .build('README.md' => 'read me', 'blargg/' => '', 'blargg/06-ld r,r.gb' => "\x00\xFF".b)
          end

          it 'gives every file by its path, without the folders' do
            expect(archive.files).to eq('README.md' => 'read me', 'blargg/06-ld r,r.gb' => "\x00\xFF".b)
          end
        end

        context 'and a root is asked for' do
          subject(:archive) { described_class.new(content, root: 'sm83-f9c3021/v1/') }

          let(:content) do
            TestRoms::TinyArchive.build('sm83-f9c3021/LICENSE' => 'MIT', 'sm83-f9c3021/v1/00.json' => '[]')
          end

          it 'gives only the files under it, by their path from it' do
            expect(archive.files).to eq('00.json' => '[]')
          end
        end

        context 'and a path starts with a tilde, which Ruby can take for the home folder of a user' do
          subject(:archive) { described_class.new(TestRoms::TinyArchive.build('~nobody-here/cpu.gb' => 'cpu')) }

          it 'gives the file by its path, as any other' do
            expect(archive.files).to eq('~nobody-here/cpu.gb' => 'cpu')
          end
        end
      end
    end
  end

  describe '#lines_of' do
    subject(:archive) { described_class.new(TestRoms::TinyArchive.build('6.log' => "first\nsecond\nthird")) }

    context 'when the archive does not have the file' do
      it { expect { archive.lines_of('7.log') }.to raise_error(KeyError, /7\.log/) }
    end

    context 'when the archive has the file' do
      it 'gives its lines, without the line breaks' do
        expect(archive.lines_of('6.log').to_a).to eq(%w[first second third])
      end
    end
  end
end

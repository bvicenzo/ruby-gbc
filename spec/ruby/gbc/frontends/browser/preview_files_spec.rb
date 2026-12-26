# frozen_string_literal: true

require 'fileutils'
require 'ruby/gbc'
require 'ruby/gbc/frontends/browser'
require 'stringio'
require 'tmpdir'

RSpec.describe Ruby::Gbc::Frontends::Browser::PreviewFiles do
  describe '#read' do
    subject(:files) { described_class.new(messages: StringIO.new, directory:) }

    let(:directory) { Ruby::Gbc::Saves::Directory.new({ 'XDG_DATA_HOME' => Dir.pwd }) }

    around { |example| Dir.mktmpdir { |folder| Dir.chdir(folder) { example.run } } }

    context 'when there is no file' do
      it { expect(files.read('abc')).to be_nil }
    end

    context 'when the file cannot be read' do
      before { FileUtils.mkdir_p('ruby-gbc/previews/abc.state') }

      it('is as if there were none') { expect(files.read('abc')).to be_nil }
    end

    context 'when it was written before' do
      it 'is what was written' do
        files.write('abc', "\x01\xFF".b)

        expect(files.read('abc')).to eq("\x01\xFF".b)
      end
    end
  end

  describe '#write' do
    subject(:files) { described_class.new(messages:, directory:) }

    let(:messages) { StringIO.new }
    let(:directory) { Ruby::Gbc::Saves::Directory.new({ 'XDG_DATA_HOME' => Dir.pwd }) }

    around { |example| Dir.mktmpdir { |folder| Dir.chdir(folder) { example.run } } }

    context 'when it cannot be written' do
      before { File.write('ruby-gbc', '') }

      it 'only says so' do
        files.write('abc', 'state')

        expect(messages.string).to match(/\Athe preview was not saved: .+\n\z/)
      end
    end
  end
end

# frozen_string_literal: true

require 'fileutils'
require 'rake'
require 'tmpdir'

RSpec.describe 'rake test_roms:report', type: :task do
  describe '#invoke' do
    subject(:task) { Rake::Task['test_roms:report'] }

    let(:directory) { Dir.mktmpdir }
    let(:document) { File.join(directory, 'docs/test-roms.md') }

    around do |example|
      Rake.with_application do
        load File.expand_path('../../rakelib/test_rom_report.rake', __dir__)
        Dir.chdir(directory) { example.run }
      end
    end

    # A report with no ROMs, because the real one takes minutes.
    before do
      allow(TestRoms::Report).to receive(:new).and_return(TestRoms::Report.new(groups: []))
      FileUtils.mkdir_p(File.dirname(document))
      File.write(document, "<!-- report -->\n<!-- /report -->\n")
    end

    after { FileUtils.remove_entry(directory) }

    it 'prints the table, and writes it in the document', :aggregate_failures do
      expect { task.invoke }.to output(TestRoms::Report::HEADER).to_stdout
      expect(File.read(document)).to eq("<!-- report -->\n#{TestRoms::Report::HEADER}<!-- /report -->\n")
    end
  end
end

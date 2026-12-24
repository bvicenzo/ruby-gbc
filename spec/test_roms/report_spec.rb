# frozen_string_literal: true

require 'tmpdir'

RSpec.describe TestRoms::Report do
  describe '#to_markdown' do
    # The ROMs are only names here, and the judge says that those with "good" in theirs pass.
    context 'when there are ROMs' do
      subject(:report) { described_class.new(groups: [group], directory:) }

      let(:directory) { Dir.mktmpdir }
      let(:group) { described_class::Group.new(title: 'A suite', patterns: ['suite/*.gb'], judge:) }
      let(:judge) { ->(path) { path.include?('good') } }

      before do
        FileUtils.mkdir_p(File.join(directory, 'suite'))
        %w[good_1 good_2 poor_1].each { |name| FileUtils.touch(File.join(directory, "suite/#{name}.gb")) }
      end

      after { FileUtils.remove_entry(directory) }

      it 'has how many of each group pass, and the names of the others' do
        expect(report.to_markdown).to eq(<<~MARKDOWN)
          | ROMs | Pass | Of | The others |
          |---|---:|---:|---|
          | A suite | 2 | 3 | `poor_1` |
        MARKDOWN
      end
    end

    context 'when the group leaves some ROMs out' do
      subject(:report) { described_class.new(groups: [group], directory:) }

      let(:directory) { Dir.mktmpdir }
      let(:group) do
        described_class::Group.new(
          title: 'A suite',
          patterns: ['*.gb'],
          judge: ->(_path) { true },
          filter: ->(path) { path.include?('dmg') }
        )
      end

      before { %w[one_dmg two_cgb].each { |name| FileUtils.touch(File.join(directory, "#{name}.gb")) } }

      after { FileUtils.remove_entry(directory) }

      it('does not count them') { expect(report.to_markdown).to include('| A suite | 1 | 1 |  |') }
    end

    context 'when a judge cannot judge a ROM' do
      subject(:report) { described_class.new(groups: [group], directory:) }

      let(:directory) { Dir.mktmpdir }
      let(:group) { described_class::Group.new(title: 'A suite', patterns: ['*.gb'], judge:) }
      let(:judge) { ->(_path) { raise Ruby::Gbc::Mappers::Unsupported, 'no such chip' } }

      before { FileUtils.touch(File.join(directory, 'strange.gb')) }

      after { FileUtils.remove_entry(directory) }

      it 'counts it as one that does not pass' do
        expect(report.to_markdown).to include('| A suite | 0 | 1 | `strange` |')
      end
    end

    context 'when many ROMs do not pass' do
      subject(:report) { described_class.new(groups: [group], directory:) }

      let(:directory) { Dir.mktmpdir }
      let(:group) { described_class::Group.new(title: 'A suite', patterns: ['*.gb'], judge: ->(_path) { false }) }

      before { (10..45).each { |number| FileUtils.touch(File.join(directory, "rom_#{number}.gb")) } }

      after { FileUtils.remove_entry(directory) }

      it('names only the first') { expect(report.to_markdown).to match(/`rom_10`, .*`rom_19` and 26 more \|$/) }
    end
  end

  # A document keeps the table between two marks, and the rest is written by hand.
  describe '#write_into' do
    subject(:report) { described_class.new(groups: [], directory: Dir.tmpdir) }

    let(:document) { File.join(Dir.mktmpdir, 'document.md') }

    after { FileUtils.remove_entry(File.dirname(document)) }

    it 'changes only what is between the marks' do
      File.write(document, "Before\n<!-- report -->\nold\n<!-- /report -->\nAfter\n")
      report.write_into(document)

      expect(File.read(document))
        .to eq("Before\n<!-- report -->\n#{report.to_markdown}<!-- /report -->\nAfter\n")
    end
  end
end

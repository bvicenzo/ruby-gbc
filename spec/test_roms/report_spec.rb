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
          | ROMs | Pass | Fail | Not run | Those that fail |
          |---|---:|---:|---:|---|
          | A suite | 2 | 1 | 0 | `poor_1` |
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

      it('does not count them') { expect(report.to_markdown).to include('| A suite | 1 | 0 | 0 |  |') }
    end

    context 'when a cartridge has a chip that the emulator does not know' do
      subject(:report) { described_class.new(groups: [group], directory:) }

      let(:directory) { Dir.mktmpdir }
      let(:group) { described_class::Group.new(title: 'A suite', patterns: ['*.gb'], judge:) }
      let(:judge) { ->(_path) { raise Ruby::Gbc::Mappers::Unsupported, 'no such chip' } }

      before { FileUtils.touch(File.join(directory, 'strange.gb')) }

      after { FileUtils.remove_entry(directory) }

      it 'counts it apart' do
        expect(report.to_markdown).to include('| A suite | 0 | 0 | 1 |  |')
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

  # The table of the document is right only if these are.
  describe 'the judges and the filters of its groups' do
    context(
      'when a ROM says its answer',
      test_rom: %w[mooneye-test-suite/acceptance/ppu/stat_irq_blocking.gb gbmicrotest/stat_write_glitch_l154_d.gb]
    ) do
      it 'is true if it passed, and false if it did not', :aggregate_failures do
        expect(described_class::ANSWERS.call(test_rom_path('mooneye-test-suite/acceptance/ppu/stat_irq_blocking.gb')))
          .to be(true)
        expect(described_class::ANSWERS.call(test_rom_path('gbmicrotest/stat_write_glitch_l154_d.gb'))).to be(false)
      end
    end

    context(
      'when a ROM for the Color says its answer',
      test_rom: %w[mooneye-test-suite/misc/boot_regs-cgb.gb mooneye-test-suite/acceptance/boot_regs-dmgABC.gb]
    ) do
      it 'runs it on that', :aggregate_failures do
        expect(described_class::COLOR_ANSWERS.call(test_rom_path('mooneye-test-suite/misc/boot_regs-cgb.gb')))
          .to be(true)
        expect(described_class::COLOR_ANSWERS.call(test_rom_path('mooneye-test-suite/acceptance/boot_regs-dmgABC.gb')))
          .to be(false)
      end
    end

    context 'when a ROM draws a picture', test_rom: %w[dmg-acid2/dmg-acid2.gb bully/bully.gb] do
      it 'is true if it is that of the suite, and false if not', :aggregate_failures do
        expect(described_class::PICTURE.call(test_rom_path('dmg-acid2/dmg-acid2.gb'))).to be(true)
        expect(described_class::PICTURE.call(test_rom_path('bully/bully.gb'))).to be(false)
      end
    end

    context 'when a ROM of Gambatte has its answer in its name' do
      let(:path) { 'late_1_dmg08_cgb04c_out3.gbc' }

      before do
        allow(TestRoms::GambatteRun)
          .to receive(:new).with(path).and_return(instance_double(TestRoms::GambatteRun, passed?: true))
      end

      it('is true if it passed') { expect(described_class::GAMBATTE.call(path)).to be(true) }
    end

    context 'when a ROM of Gambatte has the answer of the Color in its name' do
      let(:path) { 'late_1_dmg08_cgb04c_out3.gbc' }

      before do
        allow(TestRoms::GambatteRun)
          .to receive(:new)
          .with(path, model_name: 'cgb')
          .and_return(instance_double(TestRoms::GambatteRun, passed?: true))
      end

      it('is true if it passed') { expect(described_class::COLOR_GAMBATTE.call(path)).to be(true) }
    end

    context 'when the name of a ROM has the answer of a console' do
      it 'takes only those with one for the DMG', :aggregate_failures do
        expect(described_class::WITH_DMG_ANSWER.call('a/late_1_dmg08_cgb04c_out3.gbc')).to be(true)
        expect(described_class::WITH_DMG_ANSWER.call('a/late_1_dmg08_out3_cgb04c_out0.gbc')).to be(true)
        expect(described_class::WITH_DMG_ANSWER.call('a/late_1_cgb04c_out3.gbc')).to be(false)
        expect(described_class::WITH_DMG_ANSWER.call('a/late_1.gbc')).to be(false)
      end

      it 'takes only those with one for the Color, and at its normal speed', :aggregate_failures do
        expect(described_class::WITH_COLOR_ANSWER.call('a/late_1_dmg08_cgb04c_out3.gbc')).to be(true)
        expect(described_class::WITH_COLOR_ANSWER.call('a/late_1_dmg08_out3.gbc')).to be(false)
        expect(described_class::WITH_COLOR_ANSWER.call('a/late_ds_1_cgb04c_out3.gbc')).to be(false)
      end
    end

    context 'when there are pictures next to a ROM' do
      let(:directory) { Dir.mktmpdir }

      before do
        %w[one_dmg08.png two-dmg.png three_cgb04c.png four.png]
          .each { |name| FileUtils.touch(File.join(directory, name)) }
      end

      after { FileUtils.remove_entry(directory) }

      it 'takes only the ROMs with one of the DMG' do
        taken = %w[one two three four]
          .select { |name| described_class::WITH_DMG_PICTURE.call(File.join(directory, "#{name}.gb")) }

        expect(taken).to eq(%w[one two])
      end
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

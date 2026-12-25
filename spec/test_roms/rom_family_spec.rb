# frozen_string_literal: true

require 'chunky_png'
require 'tmpdir'

RSpec.describe TestRoms::RomFamily do
  describe '#size' do
    subject(:family) { described_class.new('line_*.gb', directory:, limit_in_frames: 1) }

    let(:directory) { Dir.mktmpdir }

    before { %w[line_a line_b other_a].each { |name| File.binwrite(File.join(directory, "#{name}.gb"), '') } }

    after { FileUtils.remove_entry(directory) }

    it('is how many ROMs have such a name') { expect(family.size).to eq(2) }
  end

  describe '#picture_differences' do
    subject(:family) { described_class.new('line_*.gb', directory:) }

    let(:directory) { Dir.mktmpdir }

    # Both leave a white screen, and end with LD B, B.
    before do
      { 'line_a' => ChunkyPNG::Color::WHITE, 'line_b' => ChunkyPNG::Color::BLACK }.each do |name, colour|
        File.binwrite(File.join(directory, "#{name}.gb"), RomImage.with_program([[0x40], [0x18, 0xFD]], length: 2))
        ChunkyPNG::Image.new(160, 144, colour).save(File.join(directory, "#{name}.png"))
      end
    end

    after { FileUtils.remove_entry(directory) }

    it 'has the ROMs whose screen is not as expected, and how it differs' do
      expect(family.picture_differences).to match('line_b' => /\Apixels that differ: 23040/)
    end
  end

  # JR -2 makes no sound and draws no digits.
  describe '#wrong_answers' do
    context 'when nobody says the console' do
      subject(:family) { described_class.new('nothing_*.gb', directory:) }

      let(:directory) { Dir.mktmpdir }

      before do
        %w[nothing_1_dmg08_outaudio0 nothing_2_dmg08_outaudio1].each do |name|
          File.binwrite(File.join(directory, "#{name}.gb"), RomImage.with_program([[0x18, 0xFE]], length: 1))
        end
      end

      after { FileUtils.remove_entry(directory) }

      it 'has the ROMs whose DMG does not show what their names say, and what it shows' do
        expect(family.wrong_answers).to eq('nothing_2_dmg08_outaudio1' => 'audio0')
      end
    end

    context 'when the console is the Color' do
      subject(:family) { described_class.new('nothing_*.gb', directory:, model_name: 'cgb') }

      let(:directory) { Dir.mktmpdir }

      before do
        %w[nothing_1_dmg08_outaudio1_cgb04c_outaudio0 nothing_2_dmg08_outaudio0_cgb04c_outaudio1].each do |name|
          File.binwrite(File.join(directory, "#{name}.gb"), RomImage.with_program([[0x18, 0xFE]], length: 1))
        end
      end

      after { FileUtils.remove_entry(directory) }

      it 'has the ROMs whose Color does not' do
        expect(family.wrong_answers).to eq('nothing_2_dmg08_outaudio0_cgb04c_outaudio1' => 'audio0')
      end
    end
  end

  describe '#failures' do
    subject(:family) { described_class.new('line_*.gb', directory:, limit_in_frames: 1) }

    let(:directory) { Dir.mktmpdir }

    # LD A, answer; LDH ($82), A; JR -2, as a ROM of GBMicrotest that ends at once.
    before do
      { 'line_a' => 0x01, 'line_b' => 0xFF, 'other_a' => 0xFF }.each do |name, answer|
        program = [[0x3E, answer], [0xE0, 0x82], [0x18, 0xFE]]
        image = RomImage.with_program(program, length: 3, title: 'microtest')
        File.binwrite(File.join(directory, "#{name}.gb"), image)
      end
    end

    after { FileUtils.remove_entry(directory) }

    it 'has the ROMs that did not pass, and what they said' do
      expect(family.failures).to eq('line_b' => 'the ROM got $00 and wanted $00')
    end
  end
end

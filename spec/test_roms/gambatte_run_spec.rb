# frozen_string_literal: true

require 'tmpdir'

RSpec.describe TestRoms::GambatteRun do
  describe '.answer_in' do
    context 'when the name has no answer for the DMG' do
      it('is nil') { expect(described_class.answer_in('sound/late_1_cgb04c_out3.gbc')).to be_nil }
    end

    context 'when the DMG should not do what the name says' do
      it('is nil') { expect(described_class.answer_in('late_1_dmg08_xoutaudio1low_cgb04c_outaudio1.gbc')).to be_nil }
    end

    context 'when the DMG and the Color have the same answer' do
      it('is that') { expect(described_class.answer_in('late_1_dmg08_cgb04c_outF2.gbc')).to eq('f2') }
    end

    context 'when each has its own' do
      it 'is that of the DMG' do
        expect(described_class.answer_in('late_1_dmg08_outaudio0_cgb04c_outaudio1.gbc')).to eq('audio0')
      end
    end

    context 'when it is asked for that of the Color' do
      it 'is the one after its name', :aggregate_failures do
        expect(described_class.answer_in('a_dmg08_outaudio0_cgb04c_outaudio1.gbc', model_name: 'cgb')).to eq('audio1')
        expect(described_class.answer_in('late_1_dmg08_cgb04c_outF2.gbc', model_name: 'cgb')).to eq('f2')
        expect(described_class.answer_in('late_1_dmg08_out3.gbc', model_name: 'cgb')).to be_nil
      end
    end
  end

  describe '#passed?' do
    # The second is one of the known gaps.
    context(
      'when the ROM draws digits',
      test_rom: %w[
        gambatte/window/m2int_wxA6_m0irq_2_dmg08_cgb04c_out2.gbc
        gambatte/window/m2int_wxA6_spxA7_m0irq_2_dmg08_cgb04c_out2.gbc
      ]
    ) do
      it 'is whether they are those of its name', :aggregate_failures do
        expect(described_class.new(test_rom_path('gambatte/window/m2int_wxA6_m0irq_2_dmg08_cgb04c_out2.gbc')))
          .to be_passed
        expect(described_class.new(test_rom_path('gambatte/window/m2int_wxA6_spxA7_m0irq_2_dmg08_cgb04c_out2.gbc')))
          .not_to be_passed
      end
    end

    # LD A, value; LDH (register), A, for the volume of the second channel and then its trigger; JR -2.
    context 'when the ROM makes a sound' do
      subject(:run) { described_class.new(File.join(directory, "tone_dmg08_out#{answer}.gb")) }

      let(:directory) { Dir.mktmpdir }

      before do
        program = [[0x3E, 0xF0], [0xE0, 0x17], [0x3E, 0x87], [0xE0, 0x19], [0x18, 0xFE]]
        File.binwrite(File.join(directory, "tone_dmg08_out#{answer}.gb"), RomImage.with_program(program, length: 5))
      end

      after { FileUtils.remove_entry(directory) }

      context 'but its name says silence' do
        let(:answer) { 'audio0' }

        it { expect(run).to have_attributes(passed?: false, shown: 'audio1') }
      end

      context 'and its name says so' do
        let(:answer) { 'audio1' }

        it { expect(run).to be_passed }
      end
    end

    context 'when it is asked to run the Color' do
      subject(:run) { described_class.new(path, model_name: 'cgb') }

      let(:directory) { Dir.mktmpdir }
      let(:path) { File.join(directory, 'game_dmg08_outaudio0_cgb04c_outaudio1.gb') }

      # LD A, $EF; LDH ($72), A; LDH A, ($72); INC A; LDH ($17), A; LD A, $87; LDH ($19), A; JR -2. Only the Color has the
      # register $FF72. On the DMG it reads $FF, and the volume is 0.
      before do
        volume = [[0x3E, 0xEF], [0xE0, 0x72], [0xF0, 0x72], [0x3C], [0xE0, 0x17]]
        trigger = [[0x3E, 0x87], [0xE0, 0x19], [0x18, 0xFE]]
        File.binwrite(path, RomImage.with_program(volume + trigger))
      end

      after { FileUtils.remove_entry(directory) }

      it { expect(run).to be_passed }
    end

    # JR -2, with the note of the boot ROM already faded.
    context 'when the ROM makes no sound' do
      subject(:run) { described_class.new(File.join(directory, 'nothing_dmg08_outaudio0.gb')) }

      let(:directory) { Dir.mktmpdir }

      before do
        image = RomImage.with_program([[0x18, 0xFE]], length: 1)
        File.binwrite(File.join(directory, 'nothing_dmg08_outaudio0.gb'), image)
      end

      after { FileUtils.remove_entry(directory) }

      it { expect(run).to be_passed }
    end
  end
end

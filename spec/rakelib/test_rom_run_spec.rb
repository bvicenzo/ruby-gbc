# frozen_string_literal: true

require 'fileutils'
require 'rake'
require 'tmpdir'

RSpec.describe 'rake test_roms:run', type: :task do
  describe '#invoke' do
    subject(:task) { Rake::Task['test_roms:run'] }

    let(:directory) { Dir.mktmpdir }
    let(:path) { File.join(directory, 'test.gb') }

    around do |example|
      Rake.with_application do
        load File.expand_path('../../rakelib/test_rom_run.rake', __dir__)
        example.run
      end
    rescue SystemExit
      # RSpec lets this one through, and the run would end here without a failure to show.
      raise 'The task stopped, and the example did not expect it'
    end

    before { stub_const('ENV', { 'ROM' => path }) }

    after { FileUtils.remove_entry(directory) }

    # Both programs load six registers and end with LD B, B, as those of Mooneye do.
    context 'when the ROM fails' do
      before do
        program = [[0x06, 0x42], [0x0E, 0x42], [0x16, 0x42], [0x1E, 0x42], [0x26, 0x42], [0x2E, 0x42], [0x40]]
        File.binwrite(path, RomImage.with_program(program, length: 7))
      end

      it 'fails, with the words of the ROM' do
        show_details = output("the registers have the values of a failure\n").to_stdout

        expect { task.invoke }.to fail_the_task.and(show_details).and output("The ROM did not pass.\n").to_stderr
      end
    end

    context 'when the ROM passes' do
      before do
        program = [[0x06, 3], [0x0E, 5], [0x16, 8], [0x1E, 13], [0x26, 21], [0x2E, 34], [0x40]]
        File.binwrite(path, RomImage.with_program(program, length: 7))
      end

      it 'says so' do
        expect { task.invoke }.to output("the registers have the values of a success\nThe ROM passed.\n").to_stdout
      end
    end

    context 'when the variable MODEL has no name of a console' do
      before do
        File.binwrite(path, RomImage.build)
        stub_const('ENV', { 'ROM' => path, 'MODEL' => 'gba' })
      end

      it 'fails, saying which there are' do
        expect { task.invoke }.to fail_the_task.and output("MODEL is one of these: dmg, cgb\n").to_stderr
      end
    end

    # The boot ROM of the Color leaves $11 in A, and the program passes only with that: XOR $11 gives 0, and then
    # ADD A, 3 and LD B, A put there the first value of a success.
    context 'when the Color is chosen' do
      before do
        program = [
          [0xEE, 0x11], [0xC6, 3], [0x47], [0x0E, 5], [0x16, 8], [0x1E, 13], [0x26, 21], [0x2E, 34], [0x40]
        ]
        File.binwrite(path, RomImage.with_program(program, length: 9))
        stub_const('ENV', { 'ROM' => path, 'MODEL' => 'cgb' })
      end

      it('runs the ROM on it') { expect { task.invoke }.to output(/The ROM passed/).to_stdout }
    end

    context 'when the ROM gives no answer' do
      let(:run) { instance_double(TestRoms::RomRun, result:) }
      let(:result) { TestRoms::RomResult.new(outcome: :no_answer, details: '') }

      before do
        File.binwrite(path, RomImage.build)
        allow(TestRoms::RomRun).to receive(:new).and_return(run)
      end

      it 'fails, and does not say that the ROM failed' do
        expect { task.invoke }.to fail_the_task.and output(/gave no answer in a minute/).to_stderr
      end
    end

    # The text was already shown as it arrived.
    context 'when the ROM sends its result as text' do
      let(:run) { instance_double(TestRoms::RomRun, result:) }
      let(:result) { TestRoms::RomResult.new(outcome: :passed, details: '') }

      before do
        File.binwrite(path, RomImage.build)
        allow(TestRoms::RomRun).to receive(:new).and_return(run)
      end

      it('does not repeat it') { expect { task.invoke }.to output("The ROM passed.\n").to_stdout }
    end
  end
end

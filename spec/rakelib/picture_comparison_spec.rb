# frozen_string_literal: true

require 'chunky_png'
require 'fileutils'
require 'rake'
require 'tmpdir'

RSpec.describe 'rake test_roms:compare', type: :task do
  describe '#invoke' do
    subject(:task) { Rake::Task['test_roms:compare'] }

    let(:directory) { Dir.mktmpdir }
    let(:path) { File.join(directory, 'test.gb') }

    around do |example|
      Rake.with_application do
        load File.expand_path('../../rakelib/picture_comparison.rake', __dir__)
        Dir.chdir(directory) { example.run }
      end
    rescue SystemExit
      # RSpec lets this one through, and the run would end here without a failure to show.
      raise 'The task stopped, and the example did not expect it'
    end

    # LD B, B, with the screen white.
    before do
      stub_const('ENV', { 'ROM' => path })
      File.binwrite(path, RomImage.with_program([[0x40], [0x18, 0xFD]], length: 2))
    end

    after { FileUtils.remove_entry(directory) }

    context 'when the ROM has no picture' do
      it 'fails, and says so' do
        expect { task.invoke }.to fail_the_task.and output(/has no picture for this console next to it/).to_stderr
      end
    end

    context 'when the pictures differ' do
      before { ChunkyPNG::Image.new(160, 144, ChunkyPNG::Color::BLACK).save(File.join(directory, 'test.png')) }

      it 'fails, and says where' do
        show_paths = output("tmp/pictures/test-ours.png\ntmp/pictures/test-expected.png\n").to_stdout

        expect { task.invoke }.to fail_the_task.and(show_paths).and output(/pixels that differ: 23040/).to_stderr
      end
    end

    # The one of the DMG is not equal.
    context 'when it is the picture of the console that the variable MODEL asks for' do
      before do
        stub_const('ENV', { 'ROM' => path, 'MODEL' => 'cgb' })
        ChunkyPNG::Image.new(160, 144, ChunkyPNG::Color::BLACK).save(File.join(directory, 'test-dmg.png'))
        ChunkyPNG::Image.new(160, 144, ChunkyPNG::Color::WHITE).save(File.join(directory, 'test-cgb.png'))
      end

      it('says that they are equal') { expect { task.invoke }.to output(/identical/).to_stdout }
    end

    context 'when the pictures are equal' do
      before { ChunkyPNG::Image.new(160, 144, ChunkyPNG::Color::WHITE).save(File.join(directory, 'test.png')) }

      it 'writes them, and says so', :aggregate_failures do
        expect { task.invoke }
          .to output("tmp/pictures/test-ours.png\ntmp/pictures/test-expected.png\nidentical\n").to_stdout
        expect(File).to exist(File.join(directory, 'tmp/pictures/test-ours.png'))
      end
    end
  end
end

# frozen_string_literal: true

require 'fileutils'
require 'rake'
require 'tmpdir'

RSpec.describe 'rake cpu:trace', type: :task do
  describe '#invoke' do
    subject(:task) { Rake::Task['cpu:trace'] }

    around do |example|
      Rake.with_application do
        load File.expand_path('../../rakelib/cpu_trace.rake', __dir__)
        example.run
      end
    rescue SystemExit
      # RSpec lets this one through, and the run would end here without a failure to show.
      raise 'The task stopped, and the example did not expect it'
    end

    context 'when no ROM is given' do
      before { stub_const('ENV', {}) }

      it 'fails, showing how to give one' do
        expect { task.invoke }.to fail_the_task.and output(/cpu:trace ROM=/).to_stderr
      end
    end

    context 'when a ROM is given' do
      let(:directory) { Dir.mktmpdir }
      let(:path) { File.join(directory, '06-ld r,r.gb') }

      after { FileUtils.remove_entry(directory) }

      context 'but the count is not a number' do
        before do
          File.binwrite(path, RomImage.build)
          stub_const('ENV', { 'ROM' => path, 'COUNT' => 'all' })
        end

        it('fails, saying what it takes') { expect { task.invoke }.to fail_the_task.and output(/COUNT/).to_stderr }
      end

      context 'but the count is zero' do
        before do
          File.binwrite(path, RomImage.build)
          stub_const('ENV', { 'ROM' => path, 'COUNT' => '0' })
        end

        it('fails, saying what it takes') { expect { task.invoke }.to fail_the_task.and output(/COUNT/).to_stderr }
      end

      context 'but we do not have the mapper of the cartridge' do
        before do
          File.binwrite(path, RomImage.build(type: 0x05))
          stub_const('ENV', { 'ROM' => path, 'COUNT' => '1' })
        end

        it 'fails with a sentence that says so' do
          expect { task.invoke }
            .to fail_the_task.and output("#{path}: cartridges of type MBC2 are not supported yet\n").to_stderr
        end
      end

      # As `head` does, once it has the lines it wants.
      context 'but the reader of the output leaves' do
        before do
          File.binwrite(path, RomImage.build)
          stub_const('ENV', { 'ROM' => path, 'COUNT' => '2' })
          allow($stdout).to receive(:puts).and_raise(Errno::EPIPE)
        end

        it('ends without a word') { expect { task.invoke }.not_to output.to_stderr }
      end

      context 'and there is no count' do
        before do
          File.binwrite(path, RomImage.build(replaced_bytes: { 0x0100 => 0x18, 0x0101 => 0xFE }))
          stub_const('ENV', { 'ROM' => path })
        end

        it('prints ten lines') { expect { task.invoke }.to output(/\A(A:.* PC:0100 .*\n){10}\z/).to_stdout }
      end

      context 'and the game knows the Color' do
        before do
          File.binwrite(path, RomImage.build(cgb_flag: 0x80))
          stub_const('ENV', { 'ROM' => path, 'COUNT' => '1' })
        end

        it('starts from the state of the Color') { expect { task.invoke }.to output(/\AA:11 F:80 /).to_stdout }
      end

      context 'and the original is chosen for a game that knows the Color' do
        before do
          File.binwrite(path, RomImage.build(cgb_flag: 0x80))
          stub_const('ENV', { 'ROM' => path, 'COUNT' => '1', 'MODEL' => 'dmg' })
        end

        it('starts from the state of that') { expect { task.invoke }.to output(/\AA:01 F:B0 /).to_stdout }
      end

      context 'and there is a count' do
        before do
          File.binwrite(path, RomImage.build)
          stub_const('ENV', { 'ROM' => path, 'COUNT' => '2' })
        end

        it 'prints that many lines, from the state that the boot ROM leaves' do
          expect { task.invoke }.to output(<<~TRACE).to_stdout
            A:01 F:B0 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFE PC:0100 PCMEM:00,00,00,00
            A:01 F:B0 B:00 C:13 D:00 E:D8 H:01 L:4D SP:FFFE PC:0101 PCMEM:00,00,00,CE
          TRACE
        end
      end
    end
  end
end

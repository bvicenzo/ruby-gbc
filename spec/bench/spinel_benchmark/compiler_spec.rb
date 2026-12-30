# frozen_string_literal: true

require 'fileutils'
require 'open3'
require 'tmpdir'

require_relative '../../../bench/spinel_benchmark'
require_relative '../../support/tiny_spinel'

RSpec.describe SpinelBenchmark::Compiler do
  describe '#executable' do
    subject(:compiler) { described_class.new(release:, directory:, sources: [source], copy:) }

    let(:directory) { Dir.mktmpdir }
    let(:source) { File.join(directory, 'game.rb') }
    let(:spinel) { File.join(directory, 'bin/spinel') }

    let(:copied_source) { '/copy/game.rb' }
    let(:copy) { instance_double(SpinelBenchmark::SourceCopy) }

    before do
      File.write(source, 'puts 1')
      allow(copy).to receive(:path_of).with(source, compiler: spinel).and_return(copied_source)
    end

    after { FileUtils.remove_entry(directory) }

    context 'when there is no configuration with the name' do
      let(:release) { instance_double(SpinelBenchmark::Release) }

      it 'raises UnknownConfiguration, with the names that there are' do
        unknown_name_message = 'there is no configuration "spinel, fast"; there are spinel, spinel with types, ' \
                               'spinel with types and wrapping integers, spinel with checked types'

        expect { compiler.executable(source, 'spinel, fast') }
          .to raise_error(BenchmarkTools::UnknownConfiguration, unknown_name_message)
      end
    end

    context 'when there is a configuration with the name' do
      context 'but Spinel is not built' do
        let(:release) { instance_double(SpinelBenchmark::Release, built?: false) }

        it 'raises an error with the command that builds it' do
          expect { compiler.executable(source, 'spinel') }
            .to raise_error(BenchmarkTools::Error, 'Spinel is not here: run bundle exec rake spinel:fetch')
        end
      end

      context 'and Spinel is built' do
        let(:release) { instance_double(SpinelBenchmark::Release, built?: true, compiler: spinel) }

        context 'and there is no executable' do
          context 'but Spinel refuses the program' do
            before { TinySpinel.install(spinel, TinySpinel::STRICT_COMPILER) }

            it 'raises FailedRun, with the last words of Spinel' do
              expect { compiler.executable(source, 'spinel') }
                .to raise_error(BenchmarkTools::FailedRun, /\ASpinel did not compile game\.rb.*1 refusal/m)
            end
          end

          context 'and Spinel compiles the program' do
            before { TinySpinel.install(spinel, TinySpinel::COMPILER) }

            context 'and the configuration is spinel' do
              it 'gives the program of the copy and no option' do
                expect(File.read(compiler.executable(source, 'spinel'))).to include("made with #{copied_source}\n")
              end
            end

            context 'and the configuration is spinel with types' do
              it 'gives the type seeds too' do
                expect(File.read(compiler.executable(source, 'spinel with types')))
                  .to match(%r{made with #{copied_source} --rbs \S+/spinel/sig$})
              end
            end

            context 'and the configuration is spinel with types and wrapping integers' do
              it 'gives the type seeds, and asks for integers that wrap' do
                expect(File.read(compiler.executable(source, 'spinel with types and wrapping integers')))
                  .to match(%r{/spinel/sig --int-overflow=wrap$})
              end
            end

            context 'and the configuration is spinel with checked types' do
              it 'gives the type seeds, and asks for them to be checked' do
                expect(File.read(compiler.executable(source, 'spinel with checked types')))
                  .to match(%r{/spinel/sig --cc=cc -DSP_RBS_CHECK$})
              end
            end
          end
        end

        context 'and there is an executable' do
          let(:made_at) { Time.utc(2026, 12, 27, 12) }
          let(:executable) { File.join(directory, 'game-spinel') }

          before do
            TinySpinel.install(executable, 'the one that there is')
            File.utime(made_at, made_at, executable)
          end

          context 'and a source is newer than it' do
            before { File.utime(made_at + 1, made_at + 1, source) }

            context 'but Spinel refuses the program' do
              before { TinySpinel.install(spinel, TinySpinel::STRICT_COMPILER) }

              it 'raises FailedRun, and leaves no old one to be measured by mistake', :aggregate_failures do
                expect { compiler.executable(source, 'spinel') }.to raise_error(BenchmarkTools::FailedRun)
                expect(File).not_to exist(executable)
              end
            end

            context 'and Spinel compiles the program' do
              before { TinySpinel.install(spinel, TinySpinel::COMPILER) }

              it 'gives a new one' do
                expect(File.read(compiler.executable(source, 'spinel'))).to include('made with')
              end
            end
          end

          context 'and a source was saved while Spinel compiled it' do
            before do
              File.utime(made_at + 1, made_at + 1, source)
              TinySpinel.install(spinel, TinySpinel.compiler_overtaken_by(source))
              compiler.executable(source, 'spinel')
              TinySpinel.install(spinel, TinySpinel::STRICT_COMPILER)
            end

            it 'compiles again, because it may not have what was saved' do
              expect { compiler.executable(source, 'spinel') }.to raise_error(BenchmarkTools::FailedRun)
            end
          end

          context 'and no source is newer than it' do
            before { File.utime(made_at, made_at, source) }

            it 'gives the one that there is' do
              expect(File.read(compiler.executable(source, 'spinel'))).to eq('the one that there is')
            end
          end
        end
      end
    end
  end
end

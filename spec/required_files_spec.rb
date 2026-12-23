# frozen_string_literal: true

require 'json'
require_relative 'support/sandboxed_group'

RSpec.describe RequiredFiles do
  describe '#install' do
    let(:requirement) { instance_double(TestRoms::Requirement) }
    let(:install_hook) { ->(config) { described_class.new(tag: :test_rom, requirement:).install(config) } }

    context 'when nothing declares a file' do
      subject(:sandboxed_run) { SandboxedGroup.run(&install_hook) }

      before { allow(requirement).to receive(:skip_reason) }

      it 'runs the example without asking what is missing', :aggregate_failures do
        expect(sandboxed_run.execution_result.status).to eq(:passed)
        expect(requirement).not_to have_received(:skip_reason)
      end
    end

    context 'when the tag is given without a file' do
      let(:failure) { { status: :failed, exception: having_attributes(message: /test_rom: 'path'/) } }

      context 'and it is given alone' do
        subject(:sandboxed_run) { SandboxedGroup.run(group_metadata: [{ test_rom: true }], &install_hook) }

        it 'fails the example, saying how to declare one' do
          expect(sandboxed_run.execution_result).to have_attributes(failure)
        end
      end

      context 'and it is given an empty list' do
        subject(:sandboxed_run) { SandboxedGroup.run(group_metadata: [{ test_rom: [] }], &install_hook) }

        before { allow(requirement).to receive(:skip_reason).with([]).and_return(nil) }

        it 'fails the example, saying how to declare one' do
          expect(sandboxed_run.execution_result).to have_attributes(failure)
        end
      end
    end

    context 'when a group declares a file' do
      context 'but it is missing' do
        subject(:sandboxed_run) do
          SandboxedGroup.run(group_metadata: [{ test_rom: 'sm83/00.json' }], group_hook_body:, &install_hook)
        end

        let(:group_hook_body) { -> { raise 'the group hook ran' } }

        before { allow(requirement).to receive(:skip_reason).with(['sm83/00.json']).and_return('fetch it') }

        it 'makes the example pending with the reason, before the hooks of the group run' do
          expect(sandboxed_run.execution_result).to have_attributes(status: :pending, pending_message: 'fetch it')
        end
      end

      context 'and it is there' do
        before { allow(requirement).to receive(:skip_reason).with(['sm83/00.json']).and_return(nil) }

        context 'but a group nested in it declares another one, which is missing' do
          subject(:sandboxed_run) { SandboxedGroup.run(group_metadata:, group_hook_body:, &install_hook) }

          let(:group_metadata) { [{ test_rom: 'sm83/00.json' }, { test_rom: 'sm83/01.json' }] }
          let(:group_hook_body) { -> { raise 'the nested group hook ran' } }

          before do
            allow(requirement)
              .to receive(:skip_reason)
              .with(contain_exactly('sm83/00.json', 'sm83/01.json'))
              .and_return('fetch it')
          end

          it 'makes the example pending with the reason, before the hooks of the nested group run' do
            expect(sandboxed_run.execution_result).to have_attributes(status: :pending, pending_message: 'fetch it')
          end
        end

        context 'and no other file is declared' do
          subject(:sandboxed_run) do
            SandboxedGroup.run(group_metadata: [{ test_rom: 'sm83/00.json' }], &install_hook)
          end

          it { expect(sandboxed_run.execution_result.status).to eq(:passed) }
        end
      end
    end

    context 'when an example declares a file' do
      subject(:sandboxed_run) { SandboxedGroup.run(example_metadata: { test_rom: 'sm83/00.json' }, &install_hook) }

      context 'but it is missing' do
        before { allow(requirement).to receive(:skip_reason).with(['sm83/00.json']).and_return('fetch it') }

        it 'makes the example pending with the reason' do
          expect(sandboxed_run.execution_result).to have_attributes(status: :pending, pending_message: 'fetch it')
        end
      end

      context 'and it is there' do
        before { allow(requirement).to receive(:skip_reason).with(['sm83/00.json']).and_return(nil) }

        it { expect(sandboxed_run.execution_result.status).to eq(:passed) }
      end
    end

    context 'when files are declared at several levels' do
      subject(:sandboxed_run) { SandboxedGroup.run(group_metadata:, example_metadata:, &install_hook) }

      let(:group_metadata) { [{ test_rom: %w[sm83/00.json sm83/01.json] }, {}, { test_rom: 'sm83/02.json' }] }
      let(:example_metadata) { { test_rom: 'sm83/03.json' } }

      before { allow(requirement).to receive(:skip_reason).and_return(nil) }

      it 'requires all of them for the example', :aggregate_failures do
        expect(sandboxed_run.execution_result.status).to eq(:passed)
        expect(requirement)
          .to have_received(:skip_reason)
          .with(contain_exactly('sm83/00.json', 'sm83/01.json', 'sm83/02.json', 'sm83/03.json'))
      end
    end
  end

  describe '#test_rom_path' do
    let(:requirement) { instance_double(TestRoms::Requirement, skip_reason: nil) }
    let(:install_hook) { ->(config) { described_class.new(tag: :test_rom, requirement:).install(config) } }
    let(:read_path) { -> { test_rom_path('sm83/00.json') } }

    before { allow(requirement).to receive(:path_of).with('sm83/00.json').and_return('/roms/sm83/00.json') }

    context 'when the file was not declared' do
      subject(:sandboxed_run) do
        SandboxedGroup.run(group_metadata: [{ test_rom: 'sm83/01.json' }], example_body: read_path, &install_hook)
      end

      it 'fails the example, because nothing checked the file' do
        undeclared_file_error = an_instance_of(RequiredFiles::UndeclaredFileError)
          .and(having_attributes(message: %r{sm83/00\.json}))

        expect(sandboxed_run.execution_result).to have_attributes(status: :failed, exception: undeclared_file_error)
      end
    end

    context 'when the example declared the file' do
      subject(:sandboxed_run) do
        SandboxedGroup.run(example_metadata: { test_rom: 'sm83/00.json' }, example_body: read_path, &install_hook)
      end

      it { expect(sandboxed_run.example_value).to eq('/roms/sm83/00.json') }
    end

    context 'when a group declared the file' do
      let(:group_metadata) { [{ test_rom: 'sm83/00.json' }] }

      context 'and an example reads the path' do
        subject(:sandboxed_run) { SandboxedGroup.run(group_metadata:, example_body: read_path, &install_hook) }

        it { expect(sandboxed_run.example_value).to eq('/roms/sm83/00.json') }
      end

      context 'and a hook of the group reads the path' do
        subject(:sandboxed_run) { SandboxedGroup.run(group_metadata:, group_hook_body: read_path, &install_hook) }

        it { expect(sandboxed_run.group_hook_value).to eq('/roms/sm83/00.json') }
      end
    end

    # 1000 cases per opcode: https://github.com/SingleStepTests/sm83, README.
    context 'when the tag is the one the suite installs', test_rom: 'sm83/00.json' do
      let(:cases) { File.read(test_rom_path('sm83/00.json')) }

      it { expect(JSON.parse(cases, symbolize_names: true).size).to eq(1000) }
    end
  end

  describe '#local_rom_path' do
    context 'when the tag is the one the suite installs', local_rom: 'pokemon-red.gb' do
      it { expect(File.basename(local_rom_path('pokemon-red.gb'))).to eq('pokemon-red.gb') }
    end
  end
end

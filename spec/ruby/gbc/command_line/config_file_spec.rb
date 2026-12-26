# frozen_string_literal: true

require 'fileutils'
require 'ruby/gbc/command_line'
require 'tmpdir'

RSpec.describe Ruby::Gbc::CommandLine::ConfigFile do
  describe '#read' do
    around { |example| Dir.mktmpdir { |folder| Dir.chdir(folder) { example.run } } }

    context 'when nobody names a file, and there is none in the usual place' do
      subject(:config_file) { described_class.new(nil, { 'XDG_CONFIG_HOME' => Dir.pwd }) }

      it('has the defaults') { expect(config_file.read.keys).to eq(Ruby::Gbc::Frontends::Config::DEFAULT_KEYS) }
    end

    context 'when nobody names a file, but there is one in the usual place' do
      subject(:config_file) { described_class.new(nil, { 'XDG_CONFIG_HOME' => Dir.pwd }) }

      before do
        FileUtils.mkdir_p('ruby-gbc')
        File.write('ruby-gbc/config.yml', "# açúcar\nkeys:\n  a: space\ngamepad:\n  mute: left_stick_up\n")
      end

      it 'reads it, with the names of raylib and those of the stick', :aggregate_failures do
        config = config_file.read

        expect(config.keys).to include(a: %w[space])
        expect(config.gamepad_buttons).to include(mute: %w[left_stick_up], up: %w[left_face_up])
      end
    end

    context 'when somebody names a file that is not there' do
      subject(:config_file) { described_class.new('other.yml', { 'XDG_CONFIG_HOME' => Dir.pwd }) }

      it { expect { config_file.read }.to raise_error(Errno::ENOENT) }
    end

    context 'when somebody names a file with a mistake' do
      subject(:config_file) { described_class.new('other.yml', { 'XDG_CONFIG_HOME' => Dir.pwd }) }

      before { File.write('other.yml', "keys:\n  jump: space\n") }

      it 'raises InvalidConfig, with the path and the line' do
        expect { config_file.read }
          .to raise_error(Ruby::Gbc::Frontends::Config::InvalidConfig, /\Aother\.yml, line 2: "jump" is none of a, b/)
      end
    end
  end
end

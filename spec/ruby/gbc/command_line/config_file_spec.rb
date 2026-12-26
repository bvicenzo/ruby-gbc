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

  describe '#write' do
    subject(:config_file) { described_class.new(nil, { 'XDG_CONFIG_HOME' => Dir.pwd }) }

    around { |example| Dir.mktmpdir { |folder| Dir.chdir(folder) { example.run } } }

    let(:config) { Ruby::Gbc::Frontends::Config.new.with_setting(:volume, 70) }

    context 'when there is no file, and no folder for it' do
      it 'writes one that reads back as the same', :aggregate_failures do
        config_file.write(config)

        expect(config_file.read).to eq(config)
        expect(Dir.children('ruby-gbc')).to eq(%w[config.yml])
      end
    end

    context 'when there is one that somebody wrote' do
      before do
        FileUtils.mkdir_p('ruby-gbc')
        File.write('ruby-gbc/config.yml', "# açúcar\nvolume: 20\n")
      end

      it 'keeps it beside the new one, and does not lose it the next time', :aggregate_failures do
        config_file.write(config)
        config_file.write(config.with_setting(:volume, 80))

        expect(config_file.read.settings).to include(volume: 80)
        expect(File.read('ruby-gbc/config.yml.bak')).to eq("# açúcar\nvolume: 20\n")
      end
    end

    context 'when there is one that somebody wrote, and a backup of another' do
      before do
        FileUtils.mkdir_p('ruby-gbc')
        File.write('ruby-gbc/config.yml', '# third')
        File.write('ruby-gbc/config.yml.bak', '# first')
        File.write('ruby-gbc/config.yml.bak2', '# second')
      end

      it 'keeps them all', :aggregate_failures do
        config_file.write(config)

        expect(File.read('ruby-gbc/config.yml.bak')).to eq('# first')
        expect(File.read('ruby-gbc/config.yml.bak2')).to eq('# second')
        expect(File.read('ruby-gbc/config.yml.bak3')).to eq('# third')
      end
    end

    context 'when somebody protected the file from changes' do
      before do
        FileUtils.mkdir_p('ruby-gbc')
        File.write('ruby-gbc/config.yml', '# mine', perm: 0o444)
      end

      it 'leaves it alone', :aggregate_failures do
        expect { config_file.write(config) }.to raise_error(Errno::EACCES)
        expect(File.read('ruby-gbc/config.yml')).to eq('# mine')
      end
    end

    context 'when it cannot be written' do
      before { File.write('ruby-gbc', 'a file in the place of the folder') }

      it { expect { config_file.write(config) }.to raise_error(SystemCallError) }
    end
  end
end

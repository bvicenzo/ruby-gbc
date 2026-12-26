# frozen_string_literal: true

require 'fileutils'
require 'tmpdir'
require 'ruby/gbc/command_line'

RSpec.describe Ruby::Gbc::CommandLine::BootRomFolder do
  describe '#find' do
    subject(:folder) { described_class.new({ 'XDG_DATA_HOME' => data_home }) }

    let(:data_home) { Dir.mktmpdir }

    after { FileUtils.remove_entry(data_home) }

    context 'when there is no such folder' do
      it { expect(folder.find(Ruby::Gbc::Dmg)).to be_nil }
    end

    context 'when it has the boot ROM of the other console' do
      before do
        FileUtils.mkdir_p("#{data_home}/ruby-gbc/boot-roms")
        FileUtils.touch("#{data_home}/ruby-gbc/boot-roms/cgb_boot.bin")
      end

      it { expect(folder.find(Ruby::Gbc::Dmg)).to be_nil }
    end

    context 'when it has the boot ROMs of both' do
      before do
        FileUtils.mkdir_p("#{data_home}/ruby-gbc/boot-roms")
        FileUtils.touch(%w[dmg cgb].map { |model| "#{data_home}/ruby-gbc/boot-roms/#{model}_boot.bin" })
      end

      it 'gives that of the console, which is the same for both modes of the Color', :aggregate_failures do
        expect(folder.find(Ruby::Gbc::Dmg)).to eq("#{data_home}/ruby-gbc/boot-roms/dmg_boot.bin")
        expect(folder.find(Ruby::Gbc::Cgb)).to eq("#{data_home}/ruby-gbc/boot-roms/cgb_boot.bin")
        expect(folder.find(Ruby::Gbc::Cgb::NonCgbMode)).to eq("#{data_home}/ruby-gbc/boot-roms/cgb_boot.bin")
      end
    end
  end
end

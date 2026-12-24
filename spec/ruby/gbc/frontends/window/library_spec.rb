# frozen_string_literal: true

require 'open3'
require 'ruby/gbc/frontends/window'
require 'tmpdir'

RSpec.describe Ruby::Gbc::Frontends::Window::Library do
  describe '.load' do
    # Ruby with no gems, so that this one is missing.
    context 'when the gem is not installed' do
      it 'raises NotAvailable, which says how to install it' do
        libraries = %w[--disable-gems -Ilib -rruby/gbc -rruby/gbc/frontends/window]
        output, _status = Open3.capture2e({ 'RUBYOPT' => nil }, 'ruby', *libraries, '-e', "#{described_class}.load")

        expect(output).to include('the window needs the gem raylib-bindings: run `bundle install`')
      end
    end
  end

  describe '.attach' do
    around { |example| Dir.mktmpdir { |folder| Dir.chdir(folder) { example.run } } }

    context 'when the gem has no library for this computer' do
      let(:bindings) { Module.new }

      it 'raises NotAvailable' do
        expect { described_class.attach('libraylib.so', bindings:) }
          .to raise_error(Ruby::Gbc::Frontends::Window::NotAvailable, /raylib-bindings has no libraylib\.so/)
      end
    end

    # The gem only prints a warning, and its functions are not there.
    context 'when the library is there but the system cannot open it' do
      let(:bindings) { Module.new { def self.load_lib(_path) = nil } }

      before { File.write('libraylib.so', '') }

      it 'raises NotAvailable' do
        expect { described_class.attach('libraylib.so', bindings:) }
          .to raise_error(Ruby::Gbc::Frontends::Window::NotAvailable, /cannot open libraylib\.so/)
      end
    end

    context 'when the library opens' do
      let(:bindings) { Module.new { def self.load_lib(_path) = singleton_class.attr_reader(:InitWindow) } }

      before { File.write('libraylib.so', '') }

      it { expect { described_class.attach('libraylib.so', bindings:) }.not_to raise_error }
    end
  end

  describe '.file_name' do
    context 'when the system is Linux' do
      it { expect(described_class.file_name(system: 'linux-gnu', processor: 'x86_64')).to eq('libraylib.x86_64.so') }
    end

    context 'when the system is Linux, on an ARM processor' do
      it { expect(described_class.file_name(system: 'linux-gnu', processor: 'aarch64')).to eq('libraylib.aarch64.so') }
    end

    context 'when the system is macOS' do
      it { expect(described_class.file_name(system: 'darwin25', processor: 'arm64')).to eq('libraylib.arm64.dylib') }
    end

    context 'when the system is Windows' do
      it { expect(described_class.file_name(system: 'mingw32', processor: 'x64')).to eq('libraylib.dll') }
    end
  end
end

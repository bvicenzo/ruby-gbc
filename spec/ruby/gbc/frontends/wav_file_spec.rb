# frozen_string_literal: true

require 'ruby/gbc/frontends/wav_file'
require 'tmpdir'

# https://www.mmsp.ece.mcgill.ca/Documents/AudioFormats/WAVE/WAVE.html
RSpec.describe Ruby::Gbc::Frontends::WavFile do
  describe '.new' do
    context 'when the file cannot be written' do
      it('raises the error of the system') { expect { described_class.new('.') }.to raise_error(Errno::EISDIR) }
    end
  end

  describe '#close' do
    subject(:wav) { described_class.new(path) }

    let(:directory) { Dir.mktmpdir }
    let(:path) { File.join(directory, 'sound.wav') }

    after { FileUtils.remove_entry(directory) }

    context 'when there was no sound' do
      it 'leaves a file with no samples' do
        header = ['RIFF', 36, 'WAVEfmt ', 16, 1, 2, 48_000, 192_000, 4, 16, 'data', 0].pack('A4VA8VvvVVvvA4V')
        wav.close

        expect(File.binread(path)).to eq(header)
      end
    end

    context 'when there was sound' do
      it 'leaves a file with all of it, 48 000 times a second, with two sides of 16 bits' do
        header = ['RIFF', 44, 'WAVEfmt ', 16, 1, 2, 48_000, 192_000, 4, 16, 'data', 8].pack('A4VA8VvvVVvvA4V')
        wav.add([1, -1])
        wav.add([256, -32_768])
        wav.close

        expect(File.binread(path)).to eq(header + "\x01\x00\xFF\xFF\x00\x01\x00\x80".b)
      end
    end
  end
end

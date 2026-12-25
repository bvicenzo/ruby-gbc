# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      # Writes the sound of a run to a WAV file, frame by frame, so that a long run needs no more memory than a short
      # one. The format is a list of chunks, each with a name, a size and what it holds, and all of them inside a first
      # one (https://www.mmsp.ece.mcgill.ca/Documents/AudioFormats/WAVE/WAVE.html). The sizes are known only at the end.
      class WavFile
        BITS_PER_SAMPLE = Apu::SampleBuffer::BITS_PER_SAMPLE
        SIDES = Apu::SampleBuffer::SIDES
        RATE = Apu::SampleBuffer::RATE

        # The number that stands for samples with no compression.
        PCM = 1
        # Of a sample of both sides, in bytes.
        PAIR_SIZE = BITS_PER_SAMPLE / 8 * SIDES
        FORMAT = [PCM, SIDES, RATE, RATE * PAIR_SIZE, PAIR_SIZE, BITS_PER_SAMPLE].pack('vvVVvv').freeze

        # A size is a number of 4 bytes, the low one first.
        SIZE = 'V'
        # So are the samples, with 2 bytes and a sign.
        PACKED_SAMPLES = 's<*'

        # Raises SystemCallError.
        def initialize(path)
          @file = File.open(path, 'wb')
          @samples_size = 0
          write_header
        end

        # The left and the right in turns.
        def add(samples)
          @samples_size += @file.write(samples.pack(PACKED_SAMPLES))
        end

        def close
          @file.rewind
          write_header
          @file.close
        end

        private

        def write_header
          chunks = "WAVE#{chunk('fmt ', FORMAT)}#{chunk_start('data', @samples_size)}".b

          @file.write(chunk_start('RIFF', chunks.bytesize + @samples_size), chunks)
        end

        def chunk(name, content) = chunk_start(name, content.bytesize) + content

        def chunk_start(name, size) = name.b + [size].pack(SIZE)
      end
    end
  end
end

# frozen_string_literal: true

require_relative 'frame_pacing'

module Ruby
  module Gbc
    module Frontends
      # Keeps the game at the pace of the sound card. The card plays the samples at a fixed rhythm, and the game waits
      # until there is room for more, so picture and sound never drift apart.
      #
      # The stream to the card holds two chunks: it plays one while the other waits. So what is heard is at most some 50
      # thousandths of a second late.
      class SoundPacing
        # In samples, each with its left and its right. A frame has 803.65, and what does not fill a chunk stays for the
        # next frame. If a frame had more than a chunk, now and then one would have two, and the picture would stop.
        CHUNK = (Apu::SampleBuffer::RATE * FramePacing::PERIOD).ceil
        CHUNK_SIZE = CHUNK * Apu::SampleBuffer::SIDES

        CHUNKS_IN_STREAM = 2
        # In seconds. If there is no room by then, nothing is being played: the sound system has stopped.
        STREAM_DURATION = CHUNKS_IN_STREAM * CHUNK / Apu::SampleBuffer::RATE.to_f

        # How many times the card had nothing to play, which is heard as a crackle.
        attr_reader :gaps

        # `stream` answers `room?`; `room_within?(seconds)`, which waits for it; and `submit(samples)`, which takes a
        # chunk. `clock_pacing` is for when the sound system stops.
        def initialize(stream:, clock_pacing: FramePacing.new)
          @stream = stream
          @clock_pacing = clock_pacing
          @samples = []
          @started = false
          @stopped = false
          @gaps = 0
        end

        # For who has kept the card waiting on purpose, with nothing to hear: the gaps are counted again from the next
        # chunk on.
        def start_over
          @started = false
          @gaps = 0
        end

        # Submits what the stream has room for now. The rest is for `wait`, after the picture is shown.
        def play(samples)
          @samples.concat(samples)
          submit_chunk while chunk? && @stream.room?
        end

        # Until every whole chunk is in the stream. When the sound system has stopped, the chunks are lost, and the game
        # follows the clock until there is room again.
        def wait
          return follow_clock if @stopped

          while chunk?
            return follow_clock unless @stream.room_within?(STREAM_DURATION)

            submit_chunk
          end
        end

        private

        def chunk? = @samples.size >= CHUNK_SIZE

        def submit_chunk
          @stream.submit(@samples.shift(CHUNK_SIZE))
          @stopped = false
          # There was room for two chunks, so the card had nothing. That is right only before the first one.
          @gaps += 1 if @started && @stream.room?
          @started = true
        end

        def follow_clock
          @stopped = true
          @samples.clear if chunk?
          @clock_pacing.wait
        end
      end
    end
  end
end

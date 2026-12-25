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
        CHUNK = (Apu::SampleBuffer::RATE * Ppu::FrameTiming::DOTS_PER_FRAME / FramePacing::DOTS_PER_SECOND.to_f).ceil
        CHUNK_SIZE = CHUNK * Apu::SampleBuffer::SIDES

        # In seconds. If there is no room by the time that the two chunks of a stream last, nothing is being played: the
        # sound system has stopped.
        CHUNK_DURATION = CHUNK / Apu::SampleBuffer::RATE.to_f
        STREAM_DURATION = 2 * CHUNK_DURATION

        # How many times the card had nothing to play, which is heard as a crackle.
        attr_reader :gaps

        # `stream` answers `room?`; `room_within?(seconds)`, which waits for it; and `submit(samples)`, which takes a
        # chunk.
        def initialize(stream:)
          @stream = stream
          @samples = []
          @patience = STREAM_DURATION
          @was_full = false
          @gaps = 0
        end

        # Submits what the stream has room for now. The rest is for `wait`, after the picture is shown.
        def play(samples)
          @samples.concat(samples)
          submit_chunk while chunk? && @stream.room?
        end

        # Until every whole chunk is in the stream. When the sound system has stopped, the chunks are lost, and the game
        # goes on at about its pace.
        def wait
          while chunk?
            return give_up unless @stream.room_within?(@patience)

            submit_chunk
          end
        end

        private

        def chunk? = @samples.size >= CHUNK_SIZE

        def submit_chunk
          @stream.submit(@samples.shift(CHUNK_SIZE))
          @patience = STREAM_DURATION
          return @was_full = true unless @stream.room?

          @gaps += 1 if @was_full
        end

        def give_up
          @samples.clear
          @patience = CHUNK_DURATION
        end
      end
    end
  end
end

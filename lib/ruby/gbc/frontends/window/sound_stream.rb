# frozen_string_literal: true

require_relative '../sound_latency'
require_relative '../sound_pacing'

module Ruby
  module Gbc
    module Frontends
      class Window
        # The way of the samples to the sound card, through raylib. It holds two chunks, and takes one more each time that
        # one was played. When both were, the card plays silence
        # (https://github.com/raysan5/raylib/blob/master/src/raudio.c, UpdateAudioStream and
        # ReadAudioBufferFramesInInternalFormat).
        class SoundStream
          FULL_VOLUME = 1.0
          NO_VOLUME = 0.0
          # In seconds, between two looks at the stream.
          NAP = 0.001
          # In seconds. A sound system that plays nothing for so long has stopped. A busy one may take several frames.
          LONGEST_SILENCE = 1.0

          # The stream, or nil in a computer with no sound. Raises NotAvailable when there is no raylib.
          def self.open
            Library.load
            SoundLatency.request(environment: ENV, system: RbConfig::CONFIG['host_os'])
            ::Raylib.SetTraceLogLevel(::Raylib::LOG_ERROR)
            ::Raylib.SetAudioStreamBufferSizeDefault(SoundPacing::CHUNK)
            ::Raylib.InitAudioDevice
            new if ::Raylib.IsAudioDeviceReady
          end

          private_class_method :new

          def initialize
            format = [Apu::SampleBuffer::RATE, Apu::SampleBuffer::BITS_PER_SAMPLE, Apu::SampleBuffer::SIDES]
            @stream = ::Raylib.LoadAudioStream(*format)
            @memory = FFI::MemoryPointer.new(:int16, SoundPacing::CHUNK_SIZE)
            @muted = false
            ::Raylib.PlayAudioStream(@stream)
          end

          def room? = ::Raylib.IsAudioStreamProcessed(@stream)

          # Waits for so many seconds at most, and says whether there is room.
          def room_within?(seconds)
            (seconds / NAP).ceil.times do
              return true if room?

              sleep(NAP)
            end
            room?
          end

          # A chunk, when there is room.
          def submit(samples)
            @memory.put_array_of_int16(0, samples)
            ::Raylib.UpdateAudioStream(@stream, @memory, SoundPacing::CHUNK)
          end

          def muted? = @muted

          # Takes the sound away, or gives it back. The samples go on being played, so the pace is the same.
          def toggle_mute
            @muted = !@muted
            ::Raylib.SetAudioStreamVolume(@stream, @muted ? NO_VOLUME : FULL_VOLUME)
          end

          # raylib waits for the sound system to close the device (raudio.c, CloseAudioDevice), and with no end when that
          # has stopped. The device is then left to the end of the program.
          def close
            plays = room_within?(LONGEST_SILENCE)
            ::Raylib.UnloadAudioStream(@stream)
            ::Raylib.CloseAudioDevice if plays
          end
        end
      end
    end
  end
end

# frozen_string_literal: true

require_relative '../sound_latency'
require_relative '../sound_pacing'

module Ruby
  module Gbc
    module Frontends
      class Window
        # The way of the samples to the sound card, through raylib (https://www.raylib.com/cheatsheet/cheatsheet.html).
        # It holds two chunks, and takes one more each time that one was played. When both were, the card plays silence.
        class SoundStream
          BITS_PER_SAMPLE = 16
          FULL_VOLUME = 1.0
          NO_VOLUME = 0.0
          # In seconds, between two looks at the stream.
          NAP = 0.001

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
            sides = Apu::SampleBuffer::SIDES
            @stream = ::Raylib.LoadAudioStream(Apu::SampleBuffer::RATE, BITS_PER_SAMPLE, sides)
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

          # raylib waits for the sound system to close the device, and with no end when that has stopped. The device is
          # then left to the end of the program.
          def close
            plays = room_within?(SoundPacing::STREAM_DURATION)
            ::Raylib.UnloadAudioStream(@stream)
            ::Raylib.CloseAudioDevice if plays
          end
        end
      end
    end
  end
end

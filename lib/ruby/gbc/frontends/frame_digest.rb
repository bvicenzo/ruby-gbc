# frozen_string_literal: true

require 'digest'

module Ruby
  module Gbc
    module Frontends
      # The fingerprint of all the pictures of a run, in order. Two runs with the same one drew the same pictures, and a
      # pixel that differs in any frame changes it.
      class FrameDigest
        # Each 15-bit colour as two bytes, the low one first, whatever the machine.
        PACKED_COLOURS = 'S<*'

        def initialize
          @sha256 = Digest::SHA256.new
        end

        def add(frame_buffer)
          @sha256 << frame_buffer.pack(PACKED_COLOURS)
        end

        def to_s = @sha256.hexdigest
      end
    end
  end
end

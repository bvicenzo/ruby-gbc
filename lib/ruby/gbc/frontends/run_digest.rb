# frozen_string_literal: true

require 'digest'

module Ruby
  module Gbc
    module Frontends
      # The fingerprint of all the pictures of a run, in order, or of all its samples. Two runs with the same one had
      # the same output, and a pixel or a sample that differs in any frame changes it.
      class RunDigest
        # Each 15-bit colour, or 16-bit sample, as two bytes, the low one first, whatever the machine. A negative number
        # has the same bytes as with a sign.
        PACKED_NUMBERS = 'S<*'

        def initialize
          @sha256 = Digest::SHA256.new
        end

        # The colours of a picture, or the samples of a frame.
        def add(numbers)
          @sha256 << numbers.pack(PACKED_NUMBERS)
        end

        def to_s = @sha256.hexdigest
      end
    end
  end
end

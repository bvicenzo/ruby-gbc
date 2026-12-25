# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # An I/O register that only keeps what a program writes. The bits with no use read 1, and cannot be written
      # (https://gbdev.io/pandocs/Memory_Map.html#io-registers).
      class Register
        # `writable` are the bits that a program can change, all of them 0 when the console starts, and `unused` those
        # that read 1: all the others, if nobody says. A block receives the new value at each write.
        def initialize(writable:, unused: Bits::BYTE_MASK & ~writable, &on_write)
          @writable = writable
          @unused = unused
          @on_write = on_write
          @value = 0
        end

        def read(_address) = @value | @unused

        def write(_address, value)
          @value = value & @writable
          @on_write&.call(@value)
        end
      end
    end
  end
end

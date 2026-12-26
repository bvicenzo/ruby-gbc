# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # An I/O register that only keeps what a program writes. The bits with no use read 1, and cannot be written
      # (https://gbdev.io/pandocs/Memory_Map.html#io-registers).
      class Register
        # `writable` are the bits that a program can change, and `unused` those that read 1: all the others, if nobody
        # says. `value` is what the boot ROM leaves in the first.
        def initialize(writable:, unused: Bits::BYTE_MASK & ~writable, value: 0)
          @writable = writable
          @unused = unused
          @value = value
        end

        def read(_address) = @value | @unused

        def write(_address, value)
          @value = value & @writable
        end
      end
    end
  end
end

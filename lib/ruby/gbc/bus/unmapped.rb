# frozen_string_literal: true

module Ruby
  module Gbc
    class Bus
      # Stands where no device answers. A read gives $FF, because the console raises every line to 1 before each read,
      # and a write is ignored (https://gbdev.io/pandocs/Memory_Map.html#io-registers;
      # https://gekkio.fi/files/gb-docs/gbctr.pdf, 3.1).
      class Unmapped
        NOTHING_ANSWERS = 0xFF

        def read(_address) = NOTHING_ANSWERS

        def write(_address, _value) = nil
      end
    end
  end
end

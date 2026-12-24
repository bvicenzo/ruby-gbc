# frozen_string_literal: true

module TestRoms
  # Stands for the register LY, the line that the console is drawing, until we have a PPU (plan 10). Some test ROMs wait
  # for a line before they go on. It counts the lines from the start of the run: 154 in a frame, of 456 dots each
  # (https://gbdev.io/pandocs/Rendering.html).
  class LineCounter
    ADDRESSES = [0xFF44].freeze
    DOTS_PER_LINE = 456
    LINES_PER_FRAME = 154

    def initialize(clock)
      @clock = clock
    end

    def read(_address) = (@clock.elapsed_dots / DOTS_PER_LINE) % LINES_PER_FRAME

    def write(_address, _value) = nil
  end
end

# frozen_string_literal: true

module TestRoms
  # The result that the ROMs of GBMicrotest leave in high RAM: the value that they got, the one that they wanted, and
  # whether they passed (https://github.com/aappleby/GBMicrotest#readme). Other suites use the same addresses for
  # themselves, so it only reads them for a cartridge with the title of this one.
  class HighRamValue
    TITLE = 'microtest'
    VALUE_ADDRESS = 0xFF80
    WANTED_VALUE_ADDRESS = 0xFF81
    ANSWER_ADDRESS = 0xFF82
    SUCCESS = 0x01
    FAILURE = 0xFF

    def initialize(console, title:)
      @bus = console.bus
      @readable = title == TITLE
    end

    def result
      return unless @readable

      case @bus.peek(ANSWER_ADDRESS)
      when SUCCESS then RomResult.new(outcome: :passed, details: text)
      when FAILURE then RomResult.new(outcome: :failed, details: text)
      end
    end

    def text
      return '' unless @readable

      format('the ROM got $%<value>02X and wanted $%<wanted>02X', value:, wanted:)
    end

    private

    def value = @bus.peek(VALUE_ADDRESS)

    def wanted = @bus.peek(WANTED_VALUE_ADDRESS)
  end
end

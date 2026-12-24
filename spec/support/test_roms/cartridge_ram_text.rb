# frozen_string_literal: true

module TestRoms
  # The result that Blargg's newer ROMs leave in the RAM of the cartridge: a status at $A000, three bytes that say that
  # it is there, and a text (https://github.com/retrio/gb-test-roms/blob/master/dmg_sound/readme.txt).
  class CartridgeRamText
    STATUS_ADDRESS = 0xA000
    SIGNATURE_ADDRESSES = [0xA001, 0xA002, 0xA003].freeze
    SIGNATURE = [0xDE, 0xB0, 0x61].freeze
    TEXT_ADDRESSES = (0xA004..0xBFFF)
    # The status while the test runs. When it ends, it is 0 for a success, or the number of the failure.
    RUNNING = 0x80
    SUCCESS = 0

    def initialize(bus)
      @bus = bus
    end

    def result
      return unless signed?

      status = @bus.peek(STATUS_ADDRESS)
      return if status == RUNNING

      RomResult.new(outcome: status == SUCCESS ? :passed : :failed, details: text)
    end

    # It ends with a zero.
    def text
      return '' unless signed?

      TEXT_ADDRESSES.lazy.map { |address| @bus.peek(address) }.take_while(&:positive?).map(&:chr).to_a.join
    end

    private

    def signed? = SIGNATURE_ADDRESSES.map { |address| @bus.peek(address) } == SIGNATURE
  end
end

# frozen_string_literal: true

module Ruby
  module Gbc
    module Saves
      # The clock of a cartridge as the file of a save has it, after the RAM: the registers, their latched copy, and when
      # the file was written. It has the form that BGB and VBA-M share (https://bgb.bircd.org/rtcsave.html).
      class ClockRecord
        UNSIGNED_BYTES = 'C*'
        # A number for each register and each copy, of 32 bits, and the time, of 64. The lowest byte comes first.
        FORM = 'L<10 Q<'
        SIZE = 48
        # An older one, whose time has 32 bits. It is read, and never written.
        OLD_FORM = 'L<11'
        OLD_SIZE = 44
        FORMS = { SIZE => FORM, OLD_SIZE => OLD_FORM }.freeze
        # A save with the RAM alone is good too. Its clock starts from 0.
        SIZES = [0, OLD_SIZE, SIZE].freeze

        # `time` answers `timestamp` and `seconds_since`, as `TimeOfDay` does.
        def initialize(clock:, time:)
          @clock = clock
          @time = time
        end

        # How many bytes of a file may be of the clock.
        def sizes = SIZES

        # The time never stands still, so a file always has an old one.
        def always_changes? = true

        # Puts the clock at the time that it would show now.
        def load(bytes)
          return if bytes.empty?

          *numbers, written_at = bytes.pack(UNSIGNED_BYTES).unpack(FORMS.fetch(bytes.size))
          registers, latched = numbers.each_slice(Mappers::RealTimeClock::REGISTERS).to_a
          @clock.restore(registers:, latched:)
          @clock.pass(@time.seconds_since(written_at))
        end

        def bytes = [*@clock.registers, *@clock.latched, @time.timestamp].pack(FORM).bytes
      end
    end
  end
end

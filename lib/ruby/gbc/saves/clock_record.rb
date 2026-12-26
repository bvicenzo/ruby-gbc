# frozen_string_literal: true

module Ruby
  module Gbc
    module Saves
      # The clock of a cartridge as the file of a save has it, after the RAM: the registers, their latched copy, and when
      # the file was written. It has the form that BGB and VBA-M share (https://bgb.bircd.org/rtcsave.html).
      class ClockRecord
        # A number for each register and each copy, of 32 bits, and the time, of 64. The lowest byte comes first.
        FORM = 'L<10 Q<'
        SIZE = 48
        # An older one, whose time has 32 bits. It is read, and never written.
        OLD_FORM = 'L<11'
        OLD_SIZE = 44
        FORMS = { SIZE => FORM, OLD_SIZE => OLD_FORM }.freeze
        # A save with the RAM alone is good too. Its clock starts from 0.
        SIZES = [0, OLD_SIZE, SIZE].freeze
        # In seconds. Those of the computer and those of the game do not start together, so a difference of one may only
        # be the rounding.
        SMALLEST_DELAY = 2

        # `time` answers `timestamp`, `seconds_since` and `goes_on_alone?`, as `TimeOfDay` does. The console must not
        # have run yet.
        def initialize(clock:, time:)
          @clock = clock
          @time = time
          @starts_now = true
          start_watching
        end

        # How many bytes of a file may be of the clock.
        def sizes = SIZES

        # A number that changes when the game sets the clock, and not when time passes.
        def times_set = @clock.times_set

        # Whether the time that was played is in no other place. An old file is good when the computer counted it too.
        def must_be_written_at_end? = !@time.goes_on_alone?

        # Whether no file had this clock.
        def starts_now? = @starts_now

        # Puts the clock at the time that it would show now.
        def load(bytes)
          @starts_now = bytes.empty?
          return if @starts_now

          *numbers, written_at = bytes.pack(BatteryFile::UNSIGNED_BYTES).unpack(FORMS.fetch(bytes.size))
          registers, latched = numbers.each_slice(Mappers::RealTimeClock::REGISTERS).to_a
          @clock.restore(registers:, latched:)
          @clock.pass(@time.seconds_since(written_at))
          start_watching
        end

        # The console went back to a state that was saved at some time, and has another clock now. The battery kept it
        # going since then, as when a game is closed and opened again.
        def went_back(clock, saved_at)
          @clock = clock
          @clock.pass(@time.seconds_since(saved_at))
          start_watching(played_before: @clock.console_seconds)
        end

        # The battery of a cartridge does not wait for the console, but our clock counts the time of the game. So this
        # gives it what is missing when the window was paused, or the computer slept or was slow. A clock that the game
        # stopped loses that time, as in the cartridge.
        def catch_up
          delay = @time.seconds_since(@watched_since) - @clock.console_seconds - @seconds_given
          return if delay < SMALLEST_DELAY

          @clock.pass(delay)
          @seconds_given += delay
        end

        def bytes = [*@clock.registers, *@clock.latched, @time.timestamp].pack(FORM).bytes

        private

        # What the console played before now does not count.
        def start_watching(played_before: 0)
          @watched_since = @time.timestamp
          @seconds_given = -played_before
        end
      end
    end
  end
end

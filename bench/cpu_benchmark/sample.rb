# frozen_string_literal: true

module CpuBenchmark
  Sample = Data.define(:machine_cycles, :seconds)

  # Some emulated work, and the time that this computer took to do it.
  class Sample
    MILLION = 1_000_000.0

    # In millions of machine cycles a second.
    def speed = machine_cycles / seconds / MILLION

    def +(other)
      Sample.new(machine_cycles: machine_cycles + other.machine_cycles, seconds: seconds + other.seconds)
    end
  end
end

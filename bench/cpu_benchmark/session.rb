# frozen_string_literal: true

module CpuBenchmark
  # What a process does to measure: runs interpreted for a while, starts the JIT, checks that the CPU is right, which
  # also warms the JIT up, and then takes the times.
  class Session
    # The first ROMs are short, and have much the same mix of instructions as the others.
    MEASURED_ROMS = 8

    def self.blargg(runs:)
      new(check: Workload.blargg, workload: Workload.blargg(count: MEASURED_ROMS), runs:)
    end

    def initialize(check:, workload:, runs:)
      @check = check
      @workload = workload
      @runs = runs
    end

    def measure(configuration, variant)
      @workload.run
      Configuration.start_jit(configuration)
      @check.run
      samples = Array.new(@runs) { @workload.run }

      Measurement.new(
        configuration:,
        variant:,
        machine_cycles: samples.first.machine_cycles,
        speeds: samples.map(&:speed)
      )
    end
  end
end

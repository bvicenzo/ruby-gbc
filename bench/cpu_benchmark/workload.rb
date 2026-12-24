# frozen_string_literal: true

module CpuBenchmark
  # Test ROMs, each run on a console of its own until it says that it passed. A ROM that says something else, or
  # nothing, stops the benchmark: a broken CPU may well be a fast one.
  class Workload
    DIRECTORY = File.join(TestRoms::DIRECTORY, 'blargg/cpu_instrs/individual')

    # The text is only looked at once in a while, so that looking takes no time that shows.
    STEPS_BETWEEN_LOOKS = 1_000
    # Six times what the longest of these ROMs takes.
    LIMIT_IN_STEPS = 45_000_000

    SECONDS = -> { Process.clock_gettime(Process::CLOCK_MONOTONIC) }

    # Every ROM of Blargg's `cpu_instrs`, in the order of their numbers, or only the first ones.
    def self.blargg(count: nil)
      paths = Dir[File.join(DIRECTORY, '*.gb')]
      raise Error, "the test ROMs are not here: run #{TestRoms::Requirement::FETCH_COMMAND}" if paths.empty?

      new(paths.sort.first(count || paths.size).map { |path| Ruby::Gbc::Cartridge::Loader.from_file(path) })
    end

    def initialize(cartridges, clock: SECONDS, limit_in_steps: LIMIT_IN_STEPS)
      @cartridges = cartridges
      @clock = clock
      @limit_in_steps = limit_in_steps
    end

    def run = @cartridges.map { |cartridge| run_rom(cartridge) }.reduce(:+)

    private

    # Building the console is not part of the time.
    def run_rom(cartridge)
      cable = TestRoms::SerialText.new
      console = console_with(cartridge, cable)
      start = @clock.call
      run_until_result(console, cable)
      seconds = @clock.call - start
      raise BrokenVariant, "a test ROM did not pass: #{cable.text.inspect}" unless cable.result&.passed?

      Sample.new(machine_cycles: console.bus.elapsed_dots / Ruby::Gbc::Bus::DOTS_PER_MACHINE_CYCLE, seconds:)
    end

    def console_with(cartridge, cable)
      Ruby::Gbc::Console.new(cartridge:, link: cable).tap do |console|
        console.bus.connect(TestRoms::LineCounter::ADDRESSES, TestRoms::LineCounter.new(console.bus))
      end
    end

    def run_until_result(console, cable)
      steps = 0
      while steps < @limit_in_steps && !cable.result
        take_steps(console)
        steps += STEPS_BETWEEN_LOOKS
      end
    end

    # A `while`, and not `times`, whose block would be one more call at each instruction.
    def take_steps(console)
      steps = 0
      while steps < STEPS_BETWEEN_LOOKS
        console.step
        steps += 1
      end
    end
  end
end

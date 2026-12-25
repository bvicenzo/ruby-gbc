# frozen_string_literal: true

module FrameBenchmark
  # Plays a workload, and asks many times a second in which method the processor is.
  class Profile
    # The emulator's files, wherever its folder is. The first name after it is the component.
    EMULATOR_FILE = %r{/lib/ruby/gbc/(\w+)}
    OUTSIDE = 'around the emulator'
    NAMESPACE = 'Ruby::Gbc::'

    # `collector` answers `start`, and `stop`, which gives a `Vernier::Result`.
    def initialize(workload, collector:)
      @workload = workload
      @collector = collector
    end

    def samples(configuration)
      play(configuration)
      weights = Hash.new(0)
      @collector.stop.each_sample { |stack, weight| weights[place_of(stack.frames)] += weight }

      weights.map { |(component, code), weight| ProfileSample.new(component:, code:, weight:) }
    end

    private

    def play(configuration)
      console = Ruby::Gbc::Console.new(cartridge: Ruby::Gbc::Cartridge::Loader.from_file(@workload.rom))
      frontend = ProfiledFrontend.new(@workload, collector: @collector)

      Ruby::Gbc::Frontends::Driver.new(console:, frontend:, jit: LateJit.new(configuration:)).run
    end

    # The frames of a stack come from the method that runs to the one that everything started from.
    def place_of(frames)
      component = frames.lazy.filter_map { |frame| frame.filename[EMULATOR_FILE, 1] }.first

      [component || OUTSIDE, frames.first.label.delete_prefix(NAMESPACE)]
    end
  end
end

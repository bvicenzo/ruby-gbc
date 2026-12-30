# frozen_string_literal: true

module BenchmarkTools
  # The name given is of no configuration.
  class UnknownConfiguration < Error; end

  # The ways of running Ruby. Every benchmark compares the first three.
  #
  # `start_jit` needs `Ruby::Gbc::Frontends::Jit`, which whoever measures loads with the rest of the emulator.
  #
  # In a benchmark of the CPU a JIT starts after the emulator has run interpreted for a while, and in one of a game when
  # it does for who plays. With YJIT on from the start, a method that reads a constant, and is called for the first time
  # by code already compiled, may stay interpreted for good (docs/benchmarks.md, "The JIT starts late"). The
  # configurations "at start" are there to show how much that costs.
  #
  # ZJIT looks at how a method runs a few times before it compiles it, 5 if nobody says, and with 50 it makes faster code
  # (docs/benchmarks.md, "ZJIT with more profiles"). Ruby takes this option only when it starts, so it starts with ZJIT
  # off, and `start_jit` turns it on later, as in the others.
  module Configuration
    FLAGS = {
      'interpreter' => [],
      'yjit' => [],
      'zjit' => [],
      'zjit with 50 profiles' => ['--zjit-disable', '--zjit-num-profiles=50'],
      'yjit at start' => ['--yjit'],
      'zjit at start' => ['--zjit']
    }.freeze
    COMPARED = %w[interpreter yjit zjit].freeze
    # What a game plays with if nobody says, so an optimisation is judged with it.
    TARGET = 'zjit'

    # What Ruby needs in its command line.
    def self.flags(name)
      FLAGS.fetch(name) do
        raise UnknownConfiguration, "there is no configuration #{name.inspect}; there are #{FLAGS.keys.join(', ')}"
      end
    end

    # Starts the JIT, if it is one that starts now, and makes sure that Ruby runs as it was asked to. A program that
    # Spinel compiled has none (docs/spinel.md). Spinel knows the answer to this line, and leaves the rest out.
    def self.start_jit(name)
      return if RUBY_ENGINE == 'spinel'

      jit = jit_of(name)
      started_with_ruby = flags(name).include?("--#{jit}")
      Ruby::Gbc::Frontends::Jit.compiler(jit)&.enable unless started_with_ruby
      running = Ruby::Gbc::Frontends::Jit.running
      return if running == jit

      raise FailedRun, "asked for #{name}, and Ruby runs with #{running || 'no JIT'}"
    end

    # How many frames of a game run before `start_jit`, as when it is played.
    def self.interpreted_frames(name)
      Ruby::Gbc::Frontends::Jit::INTERPRETED_FRAMES.fetch(jit_of(name) || Ruby::Gbc::Frontends::Jit::NONE)
    end

    # The name of its JIT, or nil if it has none.
    def self.jit_of(name) = Ruby::Gbc::Frontends::Jit::COMPILERS.keys.find { |jit| name.start_with?(jit) }
    private_class_method :jit_of

    # Before each frame of a game, as when it is played: gives the JIT that is on, if there is one, its time to compile.
    def self.allow_compiling
      return if RUBY_ENGINE == 'spinel'

      Ruby::Gbc::Frontends::Jit.default.allow_compiling
    end
  end
end

# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      # One of the compilers of Ruby that turn the code into machine code while it runs, or none. Whoever runs the
      # emulator starts it after the `interpreted_frames` that it needs.
      class Jit
        # This Ruby cannot run with the JIT that was asked for.
        class Unavailable < Gbc::Error; end

        # The names of their modules in RubyVM.
        COMPILERS = { 'yjit' => :YJIT, 'zjit' => :ZJIT }.freeze
        NONE = 'none'
        # How many frames of a game run before each one starts. YJIT needs a second of it, or the code gets slow for good
        # (docs/benchmarks.md, "The JIT starts late"). ZJIT starts with the game, whose first frames do little: what it
        # has to compile comes little by little, and not all at once (docs/benchmarks.md, "ZJIT without holes in the
        # sound").
        INTERPRETED_FRAMES = { 'yjit' => 60, 'zjit' => 0, NONE => 0 }.freeze
        NAMES = [*COMPILERS.keys, NONE].freeze
        # The best first. ZJIT is the faster since Ruby 4.1, and leaves no more gaps in the sound of the reference games
        # (docs/benchmarks.md, "ZJIT without holes in the sound"). A Ruby may be built without it.
        PREFERRED = %w[zjit yjit].freeze

        NANOSECONDS_IN_A_MILLISECOND = 1_000_000
        # How long a JIT may compile in each frame, so that no frame pays for all of the work. A frame has 16.7
        # thousandths of a second, and the slowest game needs 2 or 3 of them (docs/benchmarks.md, "Whole frames, plan
        # 39"). Others were tried ("ZJIT without holes in the sound").
        COMPILE_TIME_IN_A_FRAME = 4 * NANOSECONDS_IN_A_MILLISECOND

        # The module of a JIT, or nil if this Ruby does not have it.
        def self.compiler(name)
          constant = COMPILERS[name]

          RubyVM.const_get(constant) if constant && RubyVM.const_defined?(constant)
        end

        # The name of the one that is on, or nil.
        def self.running = COMPILERS.keys.find { |name| compiler(name)&.enabled? }

        # The one that is on already, which whoever started Ruby chose; or the best that this Ruby has.
        def self.default = new(running || PREFERRED.find { |name| compiler(name) } || NONE)

        # How many frames have to run before `start`.
        attr_reader :interpreted_frames

        # Raises Unavailable. Ruby runs only one JIT, and cannot turn it off.
        def initialize(name)
          @compiler = self.class.compiler(name)
          @interpreted_frames = INTERPRETED_FRAMES.fetch(name)
          running = self.class.running
          raise Unavailable, "this Ruby was built without #{name}" unless @compiler || name == NONE
          return if [nil, name].include?(running)

          raise Unavailable, "this Ruby runs with #{running} already, and not with #{name}"
        end

        # Turns it on, if it is not on already.
        def start
          @compiler&.enable
        end

        # Before each frame. A JIT that has used all its time stops until it gets more, and what is left to compile runs
        # interpreted meanwhile. The time may still run over: a JIT never stops in the middle of a method, and ZJIT asks for
        # the time only when interpreted code calls one, not when compiled code does. The last limit stays after the
        # game, until the next one starts.
        def allow_compiling
          return unless @compiler&.enabled?

          @compiler.max_compile_time_ns = @compiler.total_compile_time_ns + COMPILE_TIME_IN_A_FRAME
        end
      end
    end
  end
end

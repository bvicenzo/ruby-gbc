# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      # One of the compilers of Ruby that turn the code into machine code while it runs, or none. Whoever runs the
      # emulator starts it late, after some interpreted frames (docs/benchmarks.md, "The JIT starts late").
      class Jit
        # This Ruby was built without the JIT that was asked for.
        class Unavailable < Gbc::Error; end

        # The names of their modules in RubyVM.
        COMPILERS = { 'yjit' => :YJIT, 'zjit' => :ZJIT }.freeze
        NONE = 'none'
        NAMES = [*COMPILERS.keys, NONE].freeze
        # The fastest for this emulator (docs/benchmarks.md).
        PREFERRED = 'yjit'

        # The module of a JIT, or nil if this Ruby does not have it.
        def self.compiler(name)
          constant = COMPILERS[name]

          RubyVM.const_get(constant) if constant && RubyVM.const_defined?(constant)
        end

        # The name of the one that is on, or nil.
        def self.running = COMPILERS.keys.find { |name| compiler(name)&.enabled? }

        # The preferred one, or none if this Ruby does not have it.
        def self.default = new(compiler(PREFERRED) ? PREFERRED : NONE)

        # Raises Unavailable.
        def initialize(name)
          @compiler = self.class.compiler(name)
          raise Unavailable, "this Ruby was built without #{name}" unless @compiler || name == NONE
        end

        # Ruby runs only one, so one that is on already stays.
        def start
          @compiler&.enable unless self.class.running
        end
      end
    end
  end
end

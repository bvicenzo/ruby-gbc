# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      # One of the compilers of Ruby that turn the code into machine code while it runs, or none. Whoever runs the
      # emulator starts it late, after some interpreted frames (docs/benchmarks.md, "The JIT starts late").
      class Jit
        # This Ruby cannot run with the JIT that was asked for.
        class Unavailable < Gbc::Error; end

        # The names of their modules in RubyVM.
        COMPILERS = { 'yjit' => :YJIT, 'zjit' => :ZJIT }.freeze
        NONE = 'none'
        NAMES = [*COMPILERS.keys, NONE].freeze
        # Since Ruby 4.1 ZJIT is faster on average, but it stops the game for longer when it compiles
        # (docs/benchmarks.md, "Ruby 4.1, plan 39").
        PREFERRED = 'yjit'

        # The module of a JIT, or nil if this Ruby does not have it.
        def self.compiler(name)
          constant = COMPILERS[name]

          RubyVM.const_get(constant) if constant && RubyVM.const_defined?(constant)
        end

        # The name of the one that is on, or nil.
        def self.running = COMPILERS.keys.find { |name| compiler(name)&.enabled? }

        # The one that is on already, which whoever started Ruby chose; or the preferred one, if this Ruby has it.
        def self.default = new(running || (compiler(PREFERRED) ? PREFERRED : NONE))

        # Raises Unavailable. Ruby runs only one JIT, and cannot turn it off.
        def initialize(name)
          @compiler = self.class.compiler(name)
          running = self.class.running
          raise Unavailable, "this Ruby was built without #{name}" unless @compiler || name == NONE
          return if [nil, name].include?(running)

          raise Unavailable, "this Ruby runs with #{running} already, and not with #{name}"
        end

        # Turns it on, if it is not on already.
        def start
          @compiler&.enable
        end
      end
    end
  end
end

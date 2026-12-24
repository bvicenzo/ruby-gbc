# frozen_string_literal: true

module Ruby
  module Gbc
    module Debug
      # For whoever watches a console instruction by instruction. `Console#step` may also let a CPU at rest wait, or call
      # the handler of an interrupt; this tells what the next one will do.
      class Stepper
        # How long to wait for an interrupt: a second of the console, in dots.
        LONGEST_REST = 4_194_304

        def initialize(console)
          @console = console
          @cpu = console.cpu
        end

        # Lets a halted CPU wait until an interrupt is pending, but for no longer than a second.
        def rest
          return unless @cpu.halted?

          rest_end = @console.bus.elapsed_dots + LONGEST_REST
          @console.step until interrupt_pending? || @console.bus.elapsed_dots >= rest_end
        end

        # Whether the next step runs something, and is not one more machine cycle of rest.
        def ready? = @cpu.running? || (@cpu.halted? && interrupt_pending?)

        # Whether the next step calls the handler of an interrupt, and not the instruction at the program counter.
        def handler_next? = @cpu.interrupts_enabled? && interrupt_pending?

        private

        def interrupt_pending? = @console.interrupts.pending != 0
      end
    end
  end
end

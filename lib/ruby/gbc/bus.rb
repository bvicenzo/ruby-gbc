# frozen_string_literal: true

module Ruby
  module Gbc
    # Keeps the time: every machine cycle of the CPU goes through here, so counting them tells what time it is
    # (docs/architecture.md, Clock model).
    class Bus
      # In normal speed (https://gbdev.io/pandocs/Rendering.html).
      DOTS_PER_MACHINE_CYCLE = 4

      # The time since the console was turned on, in dots.
      attr_reader :elapsed_dots

      def initialize
        @elapsed_dots = 0
        @dots_per_machine_cycle = DOTS_PER_MACHINE_CYCLE
      end

      # A machine cycle in which the CPU does not access memory.
      def idle
        @elapsed_dots += @dots_per_machine_cycle
      end
    end
  end
end

require_relative 'bus/unmapped'

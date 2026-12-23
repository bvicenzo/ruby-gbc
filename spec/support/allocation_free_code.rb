# frozen_string_literal: true

# Checks the rule of the hot paths that no call creates a Ruby object (docs/architecture.md, Hot paths), as in
# `expect { bus.read(0xC000) }.to allocate_nothing`.
module AllocationFreeCode
  # The count is that of the whole process, so nothing else may run at the same time.
  class Matcher
    def supports_block_expectations? = true

    # The first call is not judged, because it also fills Ruby's own caches.
    def matches?(code)
      allocations_of(code)
      @allocations = allocations_of(code)

      @allocations.zero?
    end

    def failure_message = "expected the code to create no object, but each call creates #{@allocations}"

    def failure_message_when_negated = 'expected the code to create an object, but it creates none'

    def description = 'allocate nothing'

    private

    def allocations_of(code)
      allocations_before = GC.stat(:total_allocated_objects)
      code.call

      GC.stat(:total_allocated_objects) - allocations_before
    end
  end

  def allocate_nothing = Matcher.new
end

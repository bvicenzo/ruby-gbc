# frozen_string_literal: true

require 'rspec/core/sandbox'

# Runs one example inside an RSpec sandbox, so that the spec of an RSpec hook can watch what the hook does to it without
# touching the real suite. The block configures the sandbox. `group_metadata` lists the metadata of each group from the
# outermost to the innermost (one entry per nesting level). `group_hook_body` runs in a `before(:context)` of the
# innermost group and `example_body` in the example; their values are returned.
module SandboxedGroup
  Run = Data.define(:execution_result, :group_hook_value, :example_value)

  def self.run(group_metadata: [{}], example_metadata: {}, group_hook_body: -> {}, example_body: -> {})
    RSpec::Core::Sandbox.sandboxed do |config|
      yield config
      # A skip in a before(:context) hook marks RSpec.current_example, which no sandboxed example has set yet: it would
      # still be the caller's example, and the caller would be skipped instead.
      RSpec.current_example = nil
      example = nil
      group_hook_value = nil
      example_value = nil
      define_example = ->(group) do
        group.before(:context) { group_hook_value = instance_exec(&group_hook_body) }
        example = group.it('runs', **example_metadata) { example_value = instance_exec(&example_body) }
      end
      nest_groups(RSpec, group_metadata, define_example).run
      Run.new(execution_result: example.execution_result, group_hook_value:, example_value:)
    end
  end

  # Each group is defined inside the body of the one around it, as in a spec file: RSpec announces a top-level group
  # only when its whole body is defined.
  def self.nest_groups(parent, group_metadata, define_example)
    metadata, *nested_metadata = group_metadata

    parent.describe('a sandboxed group', **metadata) do
      next define_example.call(self) if nested_metadata.empty?

      SandboxedGroup.nest_groups(self, nested_metadata, define_example)
    end
  end
end

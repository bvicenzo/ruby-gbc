# frozen_string_literal: true

# Matchers for the specs of rake tasks.
module TaskFailure
  # Matches a block that ends the process with status 1, as `abort` does, which is what a shell reads as a failure.
  def fail_the_task = raise_error(an_instance_of(SystemExit).and(having_attributes(status: 1)))
end

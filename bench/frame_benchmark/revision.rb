# frozen_string_literal: true

require 'open3'
require 'tmpdir'

module FrameBenchmark
  Revision = Data.define(:name, :root)

  # A version of the emulator's code, and the folder where it is.
  class Revision
    REPOSITORY = File.expand_path('../..', __dir__)
    BEFORE = 'before'
    NOW = 'now'

    # The files as they are, even those that are not in a commit yet.
    def self.current = new(name: NOW, root: REPOSITORY)

    # Gives the block a copy of a commit's code, which is there only until the block ends.
    def self.checked_out(commit)
      Dir.mktmpdir('ruby-gbc-') do |directory|
        root = File.join(directory, 'worktree')
        git('worktree', 'add', '--detach', root, commit)
        begin
          yield new(name: BEFORE, root:)
        ensure
          git('worktree', 'remove', '--force', root)
        end
      end
    end

    def self.git(*)
      output, status = Open3.capture2e('git', '-C', REPOSITORY, *)
      raise BenchmarkTools::Error, output unless status.success?
    end
    private_class_method :git
  end
end

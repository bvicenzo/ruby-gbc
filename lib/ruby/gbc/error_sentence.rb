# frozen_string_literal: true

module Ruby
  module Gbc
    # Says in a few words why something failed, for who plays. Ruby writes "No such file or directory @ rb_sysopen -
    # game.gb", with the name of its own function in the middle.
    module ErrorSentence
      PATH = / - (.+)\z/m

      # With the file, when Ruby says which one it was.
      def self.of(error)
        path = error.message[PATH, 1] if error.is_a?(SystemCallError)

        [path, reason(error)].compact.join(': ')
      end

      # Without the file.
      def self.reason(error) = error.is_a?(SystemCallError) ? error.class.new.message : error.message
    end
  end
end

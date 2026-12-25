# frozen_string_literal: true

require_relative '../gbc'

module Ruby
  module Gbc
    # What the program `ruby-gbc` does with its arguments. Whatever goes wrong ends in one sentence, and not in the
    # internal details of Ruby.
    class CommandLine
      # The arguments make no sense. The message says why.
      class InvalidUsage < Gbc::Error; end

      # The console that was asked for does not exist here yet.
      class ModelNotAvailable < Gbc::Error; end

      USAGE = <<~TEXT
        Usage: ruby-gbc ROM [options]
               ruby-gbc run ROM [options]

        The first plays in a window, and the second with none. `--help` after either explains its options.
      TEXT
      VERSION_TEXT = "ruby-gbc #{VERSION}".freeze

      SUCCESS = 0
      FAILURE = 1
      # What a shell gives for a program that Ctrl+C ended.
      INTERRUPTED = 130

      def initialize(arguments, output: $stdout, errors: $stderr)
        @arguments = arguments
        @output = output
        @errors = errors
      end

      # Gives the exit code of the program.
      def call
        check_arguments
        command.call
        # What Ruby still keeps would only fail to be written after the exit code is given.
        @output.flush
        SUCCESS
      rescue Errno::EPIPE
        # Who was reading the output, such as `head`, has read enough.
        SUCCESS
      rescue InvalidUsage => error
        fail_with("#{error.message}\n#{USAGE}")
      rescue Gbc::Error => error
        fail_with(error.message)
      rescue SystemCallError => error
        fail_with(sentence_of(error))
      rescue Interrupt
        INTERRUPTED
      end

      private

      def check_arguments
        broken = @arguments.find { |argument| !argument.valid_encoding? }
        raise InvalidUsage, "#{broken.inspect} is not text in UTF-8" if broken
        raise InvalidUsage, 'one of the arguments is empty' if @arguments.any?(&:empty?)
      end

      # A ROM in a file that is called just `run` is `./run`.
      def command
        return Run.new(@arguments.drop(1), output: @output, errors: @errors) if @arguments.first == 'run'

        Play.new(@arguments, output: @output, errors: @errors)
      end

      def fail_with(message)
        @errors.puts "ruby-gbc: #{message}"
        FAILURE
      end

      # Ruby writes "No such file or directory @ rb_sysopen - game.gb", with the name of its own function in the middle.
      def sentence_of(error)
        path = error.message[/ - (.+)\z/m, 1]

        [path, error.class.new.message].compact.join(': ')
      end
    end
  end
end

require_relative 'command_line/play'
require_relative 'command_line/run'

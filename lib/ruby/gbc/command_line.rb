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
        Usage: ruby-gbc run ROM [options]

        `ruby-gbc run --help` explains the options.
      TEXT
      HELP_OPTIONS = %w[-h --help].freeze
      VERSION_TEXT = "ruby-gbc #{VERSION}".freeze
      VERSION_OPTIONS = %w[-v --version].freeze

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
        run_command(*@arguments)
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

      def run_command(command = nil, *arguments)
        case command
        when 'run' then Run.new(arguments, output: @output).call
        when *HELP_OPTIONS then @output.puts(USAGE)
        when *VERSION_OPTIONS then @output.puts(VERSION_TEXT)
        when nil then raise InvalidUsage, 'what should it do?'
        else raise InvalidUsage, "there is no command #{command.inspect}"
        end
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

require_relative 'command_line/run'

# frozen_string_literal: true

require 'fileutils'
require_relative '../config_folder'
require_relative '../frontends/config'
require_relative '../frontends/window'
require_relative '../saves'

module Ruby
  module Gbc
    class CommandLine
      # The file with the choices of the user: the one that the command line names, or config.yml in its usual place,
      # which may not exist.
      class ConfigFile
        NAME = 'config.yml'
        # Of the copy of a file that somebody wrote by hand.
        BACKUP_SUFFIX = '.bak'

        def initialize(named_path, environment = ENV)
          @named_path = named_path
          @config_folder = ConfigFolder.new(environment)
        end

        # Gives a Frontends::Config. Raises Config::InvalidConfig, with the path, or Ruby's own SystemCallError when the
        # file cannot be read.
        def read
          return Frontends::Config.new unless @named_path || File.exist?(path)

          Frontends::Config.parse(
            File.read(path, encoding: Encoding::UTF_8),
            key_names: Frontends::Window::Keyboard.names,
            gamepad_button_names: Frontends::Window::Gamepad.names
          )
        rescue Frontends::Config::InvalidConfig => error
          raise Frontends::Config::InvalidConfig, "#{path}, #{error.message}"
        end

        # The comments that somebody wrote in the file are lost, so a file written by hand is kept beside the new one.
        # Raises Ruby's own SystemCallError.
        def write(config)
          raise Errno::EACCES, path if File.exist?(path) && !File.writable?(path)

          FileUtils.cp(path, new_backup_path) if by_hand?
          Saves::AtomicFile.new(path).write(config.to_yaml)
        end

        private

        def by_hand?
          File.exist?(path) && !File.binread(path).start_with?(Frontends::Config::HEADER.b)
        end

        # A backup is never written over: config.yml.bak, config.yml.bak2 and so on.
        def new_backup_path
          first = "#{path}#{BACKUP_SUFFIX}"
          return first unless File.exist?(first)

          (2..).each { |number| return "#{first}#{number}" unless File.exist?("#{first}#{number}") }
        end

        def path = @named_path || @config_folder.path_of(NAME)
      end
    end
  end
end

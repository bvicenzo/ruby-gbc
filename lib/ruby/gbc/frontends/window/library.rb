# frozen_string_literal: true

module Ruby
  module Gbc
    module Frontends
      class Window
        # raylib, a library written in C that opens windows, draws with the graphics card and reads the keyboard and
        # gamepads (https://www.raylib.com). The gem raylib-bindings has it ready for each system.
        module Library
          GEM = 'raylib-bindings'
          # One of the functions that the gem has only after the library opens.
          FUNCTION = :InitWindow

          # Once for the whole program. Raises NotAvailable.
          def self.load
            return if @loaded

            load_gem
            name = file_name(system: RbConfig::CONFIG['host_os'], processor: RbConfig::CONFIG['host_cpu'])
            attach(File.join(Gem.loaded_specs.fetch(GEM).full_gem_path, 'lib', name), bindings: ::Raylib)
            @loaded = true
          end

          # Its constants are then there, but none of its functions. Raises NotAvailable.
          def self.load_gem
            require 'raylib'
          rescue LoadError
            raise NotAvailable, "the window needs the gem #{GEM}: run `bundle install`"
          end

          # The gem only prints a warning when the library does not open, and the program would stop later on, at the
          # first function that it calls.
          def self.attach(path, bindings:)
            name = File.basename(path)
            raise NotAvailable, "#{GEM} has no #{name} for this computer" unless File.exist?(path)

            bindings.load_lib(path)
            return if bindings.respond_to?(FUNCTION)

            raise NotAvailable, "the system cannot open #{name}: it may need another library, such as libOpenGL.so.0"
          end

          def self.file_name(system:, processor:)
            case system
            when /mingw|mswin/ then 'libraylib.dll'
            when /darwin/ then "libraylib.#{processor}.dylib"
            else "libraylib.#{processor}.so"
            end
          end
        end
      end
    end
  end
end

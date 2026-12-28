# frozen_string_literal: true

module SpinelBenchmark
  # Runs a program that Spinel compiled, in the way `BenchmarkTools::RubyProcess` runs a script.
  class CompiledProcess
    def initialize(program, compiler: Compiler.new)
      @program = program
      @compiler = compiler
    end

    # Makes the executable of a configuration, so that the compilation, which takes minutes and heats the processor up, is
    # over before anything is measured.
    def prepare(configuration)
      @compiler.executable(@program, configuration)
    end

    # The last line that the program prints. It gets the name of the configuration, and then the others.
    def last_line(configuration, *)
      BenchmarkTools::LastLine.of([@compiler.executable(@program, configuration)], [configuration, *])
    end
  end
end

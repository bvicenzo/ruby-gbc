# frozen_string_literal: true

module SpinelBenchmark
  # Runs a program that Spinel compiled, in the way `BenchmarkTools::RubyProcess` runs a script.
  class CompiledProcess
    def initialize(program, compiler: Compiler.new)
      @program = program
      @compiler = compiler
    end

    # The last line that the program prints. It gets the name of the configuration, and then the others.
    def last_line(configuration, *)
      BenchmarkTools::LastLine.of([@compiler.executable(@program, configuration)], [configuration, *])
    end
  end
end

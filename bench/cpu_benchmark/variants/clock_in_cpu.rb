# frozen_string_literal: true

# The clock kept by the CPU, and not by the bus. An access whose address or value takes another access goes through a
# method, because the clock has to advance after that one.
CpuBenchmark::SourceRewrite.load(
  'bus.rb',
  {
    /attr_reader :elapsed_dots\n/ => '',
    /^        @elapsed_dots = 0\n/ => "        @cpu = nil\n",
    /^        @elapsed_dots \+= @dots_per_machine_cycle\n\n/ => '',
    /^        @elapsed_dots \+= @dots_per_machine_cycle\n/ => "        @cpu.idle\n",
    /^        @elapsed_dots -= @dots_per_machine_cycle\n/ => '',
    /^        machine_cycles = .*\n/ => '',
    /^        @elapsed_dots \+= machine_cycles.*\n/ => "        @cpu.idle_until(dot)\n"
  }
)
CpuBenchmark::SourceRewrite.load('console.rb', { /@bus\.elapsed_dots/ => '@cpu.elapsed_dots' })
CpuBenchmark::SourceRewrite.load(
  'cpu.rb',
  {
    /^        @bus = bus\n/ => <<~RUBY.gsub(/^(?=.)/, '        '),
      @bus = bus
      bus.cpu = self
      @elapsed_dots = 0
      @dots_per_machine_cycle = 4
    RUBY
    /^        byte = @bus\.read/ => "        @elapsed_dots += @dots_per_machine_cycle\n        byte = @bus.read",
    'execute(@bus.read(' => 'execute(read_byte(',
    '@bus.idle' => '@elapsed_dots += @dots_per_machine_cycle'
  }
)
CpuBenchmark::SourceRewrite.load(
  'cpu/loads.rb',
  {
    '@bus.idle' => '@elapsed_dots += @dots_per_machine_cycle',
    /^( +)(@bus\.write)/ => '\1@elapsed_dots += @dots_per_machine_cycle; \2',
    /^( +)(\w+ = @bus\.read)/ => '\1@elapsed_dots += @dots_per_machine_cycle; \2'
  }
)
%w[cpu/arithmetic.rb cpu/control_flow.rb].each do |file|
  CpuBenchmark::SourceRewrite.load(file, { '@bus.idle' => '@elapsed_dots += @dots_per_machine_cycle' })
end
%w[cpu/dispatch.rb cpu/prefixed_dispatch.rb].each do |file|
  CpuBenchmark::SourceRewrite.load(file, { '@bus.read(' => 'read_byte(', '@bus.write(' => 'write_byte(' })
end

module Ruby
  module Gbc
    class Bus
      attr_writer :cpu

      # The devices are built before the CPU, when the time is 0.
      def elapsed_dots = @cpu ? @cpu.elapsed_dots : 0
    end

    class Cpu
      attr_reader :elapsed_dots

      def idle
        @elapsed_dots += @dots_per_machine_cycle
      end

      def idle_until(dot)
        machine_cycles = (dot - @elapsed_dots).ceildiv(@dots_per_machine_cycle)
        @elapsed_dots += machine_cycles * @dots_per_machine_cycle if machine_cycles.positive?
      end

      private

      def read_byte(address)
        @elapsed_dots += @dots_per_machine_cycle
        @bus.read(address)
      end

      def write_byte(address, value)
        @elapsed_dots += @dots_per_machine_cycle
        @bus.write(address, value)
      end
    end
  end
end

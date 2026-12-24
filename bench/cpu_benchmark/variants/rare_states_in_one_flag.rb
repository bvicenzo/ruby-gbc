# frozen_string_literal: true

# One question at each instruction, "is there anything unusual?", in the place of three: whether the CPU is at rest,
# whether EI has just run, and whether HALT failed.
CpuBenchmark::SourceRewrite.load(
  'cpu.rb',
  {
    /^        @locked = false\n/ => "        @locked = false\n        @unusual = false\n",
    /^      def step\n/ => <<~RUBY.gsub(/^(?=.)/, '      '),
      def step
        return unusual_step if @unusual
        return call_interrupt_handler if @interrupts_enabled && @interrupts.pending != 0

        execute(fetch_byte)
      end

      def unusual_step
        any_step
        @unusual = !@running || @enabling_interrupts || @repeating_byte
      end

      def any_step
    RUBY
    /^        step\n/ => "        any_step\n",
    /^        @running = false\n/ => "        @running = false\n        @unusual = true\n",
    /^          @running = false\n/ => "          @running = false\n          @unusual = true\n",
    /^        @enabling_interrupts = true\n/ => "        @enabling_interrupts = true\n        @unusual = true\n",
    /^          @repeating_byte = true\n/ => "          @repeating_byte = true\n          @unusual = true\n"
  }
)

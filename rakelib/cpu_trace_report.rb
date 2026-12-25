# frozen_string_literal: true

require_relative '../lib/ruby/gbc'

# What `rake cpu:trace` prints: the state of the CPU before each of the first instructions of a cartridge.
class CpuTraceReport
  DEFAULT_COUNT = '10'

  # How many instructions the variable COUNT asks for. It is not LINES, where a shell keeps the height of the terminal.
  def self.requested_count(usage:)
    count = Integer(ENV.fetch('COUNT', DEFAULT_COUNT), exception: false)
    return count if count&.positive?

    abort "COUNT is how many instructions to print, from 1 on: #{usage}"
  end

  def initialize(cartridge:, count:, model: Ruby::Gbc::Dmg)
    @console = Ruby::Gbc::Console.new(cartridge:, model:)
    @cpu = @console.cpu
    @tracer = Ruby::Gbc::Debug::Tracer.new(cpu: @cpu, bus: @console.bus)
    @stepper = Ruby::Gbc::Debug::Stepper.new(@console)
    @count = count
  end

  # Prints as it goes, because a trace may be long. The call of an interrupt's handler has no line of its own. The trace
  # ends early when the CPU runs no more instructions, and says why.
  def print
    @count.times do
      @stepper.rest
      break warn("No more lines: #{reason_to_end}.") unless @stepper.ready?

      @console.step if @stepper.handler_next?
      puts @tracer.line
      @console.step
    end
  end

  private

  def reason_to_end
    return 'HALT put the CPU to rest, and nothing woke it up in a second' if @cpu.halted?
    return 'STOP put the console to rest' if @cpu.stopped?

    format('the undefined opcode $%02X locked the CPU up', @cpu.locking_opcode)
  end
end

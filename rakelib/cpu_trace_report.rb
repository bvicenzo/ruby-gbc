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

  def initialize(cartridge:, count:)
    bus = Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge))
    @cpu = Ruby::Gbc::Cpu.new(bus:, registers: Ruby::Gbc::Dmg.registers_after_boot(cartridge.header))
    @tracer = Ruby::Gbc::Debug::Tracer.new(cpu: @cpu, bus:)
    @count = count
  end

  # Prints as it goes, because a trace may be long. It ends early when the CPU runs no more instructions, and says why.
  def print
    @count.times do
      break warn("No more lines: #{reason_to_end}.") unless @cpu.running?

      puts @tracer.line
      @cpu.step
    end
  end

  private

  def reason_to_end
    return 'HALT put the CPU to rest' if @cpu.halted?
    return 'STOP put the console to rest' if @cpu.stopped?

    format('the undefined opcode $%02X locked the CPU up', @cpu.locking_opcode)
  end
end

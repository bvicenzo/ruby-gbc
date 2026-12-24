# frozen_string_literal: true

require 'json'

# The sm83 cases, 1000 for each opcode: the registers and the memory before and after one instruction, and what the CPU
# does on each machine cycle (https://github.com/SingleStepTests/sm83). As in
# `expect(Sm83Cases.load(path)).to agree_with_the_cpu`.
module Sm83Cases
  SAMPLE_SIZE = 20

  # One example of one instruction. The cases also have `ie`, the interrupt enable register, but only before the
  # instruction, so there is nothing to compare it with.
  class Case
    REGISTER_KEYS = {
      accumulator: :a,
      flags: :f,
      register_b: :b,
      register_c: :c,
      register_d: :d,
      register_e: :e,
      register_h: :h,
      register_l: :l,
      stack_pointer: :sp,
      program_counter: :pc
    }.freeze
    IDLE = FlatBus::IDLE_CYCLE.last

    def initialize(attributes)
      @attributes = attributes
    end

    def name = @attributes.fetch(:name)

    # Runs the instruction, and tells the first thing that the CPU did in another way; nil when there is none.
    def difference
      bus = FlatBus.new(initial.fetch(:ram).to_h)
      cpu = Ruby::Gbc::Cpu.new(bus:, registers: registers_in(initial), interrupts_enabled: enabled?(initial))
      run_instruction(cpu, bus)

      found = cpu_difference(cpu) || memory_difference(bus.bytes) || cycle_difference(bus.cycles)
      found && "#{name}: #{found}"
    end

    private

    # The cases of HALT have two cycles more than the instruction takes: those of a CPU that is already at rest.
    def run_instruction(cpu, bus)
      cpu.step
      cpu.step while cpu.halted? && bus.cycles.size < @attributes.fetch(:cycles).size
    end

    def initial = @attributes.fetch(:initial)

    def final = @attributes.fetch(:final)

    def registers_in(state) = Ruby::Gbc::Cpu::Registers.new(**REGISTER_KEYS.transform_values { |key| state.fetch(key) })

    def enabled?(state) = state.fetch(:ime) == 1

    # Only the cases of EI have `ei`.
    def enabling?(state) = state.fetch(:ei, 0) == 1

    def cpu_difference(cpu) = register_difference(cpu.registers) || interrupt_difference(cpu)

    def interrupt_difference(cpu)
      if cpu.interrupts_enabled? != enabled?(final)
        compare('interrupts_enabled', cpu.interrupts_enabled?, enabled?(final))
      elsif cpu.enabling_interrupts? != enabling?(final)
        compare('enabling_interrupts', cpu.enabling_interrupts?, enabling?(final))
      end
    end

    def register_difference(registers)
      expected_values = registers_in(final).to_h
      register, value = registers.to_h.find { |name, value| value != expected_values.fetch(name) }
      return unless register

      compare(register, hexadecimal(value), hexadecimal(expected_values.fetch(register)))
    end

    # A byte written where the case has none shows in the cycles.
    def memory_difference(bytes)
      address, expected_byte = final.fetch(:ram).find { |address, byte| bytes.fetch(address, 0) != byte }
      return unless address

      compare("the byte at #{hexadecimal(address)}", hexadecimal(bytes.fetch(address, 0)), hexadecimal(expected_byte))
    end

    def cycle_difference(cycles)
      expected_cycles = @attributes.fetch(:cycles).map { |cycle| cycle.last == IDLE ? FlatBus::IDLE_CYCLE : cycle }
      return if cycles == expected_cycles

      compare('the cycles', list(cycles), list(expected_cycles), verb: 'are')
    end

    def compare(subject, actual, expected, verb: 'is') = "#{subject} #{verb} #{actual}, but the case has #{expected}"

    def list(cycles)
      descriptions = cycles.map do |address, value, kind|
        [address, value].compact.map { |number| hexadecimal(number) }.push(kind).join(' ')
      end

      "[#{descriptions.join(', ')}]"
    end

    def hexadecimal(number) = format('$%X', number)
  end

  # Shows one difference and no more: a wrong instruction usually fails hundreds of cases in the same way.
  class Matcher
    attr_reader :failure_message

    def matches?(cases)
      @failure_message = cases.empty? ? 'expected at least one case' : cases.lazy.filter_map(&:difference).first

      @failure_message.nil?
    end

    def failure_message_when_negated = 'expected some case to differ from the CPU, but every one agrees'

    def description = 'agree with the CPU'
  end

  def self.load(path) = JSON.parse(File.read(path), symbolize_names: true).map { |attributes| Case.new(attributes) }

  # Enough for the fast suite (plans/00-test-rom-harness.md, decision 4).
  def self.sample(path) = load(path).first(SAMPLE_SIZE)

  def agree_with_the_cpu = Matcher.new
end

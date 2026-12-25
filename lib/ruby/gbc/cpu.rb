# frozen_string_literal: true

require_relative 'cpu/flags'
require_relative 'cpu/no_speed_switch'
require_relative 'cpu/no_video_dma'
require_relative 'cpu/registers'
require_relative 'cpu/loads'
require_relative 'cpu/arithmetic'
require_relative 'cpu/logic'
require_relative 'cpu/rotations'
require_relative 'cpu/single_bits'
require_relative 'cpu/control_flow'
require_relative 'cpu/dispatch'
require_relative 'cpu/prefixed_dispatch'

module Ruby
  module Gbc
    # The processor of the console, a Sharp SM83 (https://gbdev.io/pandocs/CPU_Registers_and_Flags.html). It runs one
    # instruction at each `step`, and reaches everything else through the bus, whose clock advances at every access.
    #
    # The hardware reads the next opcode while it finishes an instruction (https://gekkio.fi/files/gb-docs/gbctr.pdf,
    # 6.1). Here an instruction starts by reading its own opcode, which puts every access on the same machine cycle.
    class Cpu
      include Loads
      include Arithmetic
      include Logic
      include Rotations
      include SingleBits
      include ControlFlow
      include Dispatch
      include PrefixedDispatch

      # The call of a handler discards the request some dots after its last access. SameBoy says 2
      # (https://github.com/LIJI32/SameBoy/blob/master/Core/sm83_cpu.c, `GB_cpu_run`), and Gambatte's
      # `irq_precedence/late_m0irq_retrigger_2` wants 3 (plans/10-ppu-registers-and-timing.md, decision 4).
      DOTS_UNTIL_REQUEST_IS_DISCARDED = 3
      # At double speed the same ROMs want this one.
      DOTS_UNTIL_REQUEST_IS_DISCARDED_AT_DOUBLE_SPEED = 0

      # The address of the next byte to read. `next_instruction` is where the next instruction is.
      attr_reader :program_counter

      # What else STOP may do. A CPU has only one speed until somebody gives it another of these.
      attr_writer :speed_switch

      # Who copies to video RAM while the CPU waits, and is told when the CPU rests and wakes up. There is nobody until
      # somebody gives it another of these.
      attr_writer :video_dma

      # `interrupts` is where the devices request theirs, and `joypad` says when a button takes the console out of STOP.
      # `interrupts_enabled` is the switch IME, which is off when a game starts
      # (https://gbdev.io/pandocs/Interrupts.html).
      def initialize(
        bus:,
        interrupts: InterruptController.new,
        joypad: Joypad.new(interrupts:),
        registers: Registers.new,
        interrupts_enabled: false
      )
        @bus = bus
        @interrupts = interrupts
        @joypad = joypad
        @speed_switch = NoSpeedSwitch.new
        @video_dma = NoVideoDma.new
        @dots_until_request_is_discarded = DOTS_UNTIL_REQUEST_IS_DISCARDED
        load_registers(registers)
        @interrupts_enabled = interrupts_enabled
        @enabling_interrupts = false
        @opcode_held = false
        @next_opcode = 0
        @next_opcode_address = 0
        @running = true
        @halted = false
        @stopped = false
        @locked = false
        @locking_opcode = 0
      end

      # Runs the instruction at the program counter, or calls the handler of a pending interrupt. A CPU that is halted,
      # stopped or locked up only lets one machine cycle pass.
      def step
        return step_at_rest unless @running
        return call_interrupt_handler if @interrupts_enabled && @interrupts.pending != 0
        return run_held_opcode if @opcode_held

        finish_enabling_interrupts if @enabling_interrupts
        execute(fetch_byte)
      end

      # The CPU stops for a copy to video RAM. The hardware reads an opcode while the instruction before it ends, so the
      # CPU has the next one already, whatever the copy does to it (plans/29-vram-dma.md, decision 2).
      def make_way_for_copy
        if @opcode_held
          @bus.idle
        else
          @next_opcode_address = @program_counter
          @next_opcode = fetch_byte
          @opcode_held = true
        end
        @video_dma.run
      end

      # A copy of the registers. It creates an object, so it is not for hot paths.
      def registers
        Registers.new(
          accumulator: @accumulator,
          flags: @flags.to_byte,
          register_b: @register_b,
          register_c: @register_c,
          register_d: @register_d,
          register_e: @register_e,
          register_h: @register_h,
          register_l: @register_l,
          stack_pointer: @stack_pointer,
          program_counter: @program_counter
        )
      end

      # The address of the next instruction. It is the program counter, unless the CPU read that opcode ahead.
      def next_instruction = @opcode_held ? @next_opcode_address : @program_counter

      # Whether the next step calls the handler of an interrupt. The instruction after HALT comes first if a copy to video
      # RAM waited for the CPU to wake up.
      def handler_next?
        @interrupts_enabled && @interrupts.pending != 0 && (@running || !@video_dma.waiting?)
      end

      # Whether the CPU takes interrupts at all. The documentation calls it IME, and no program can read it.
      def interrupts_enabled? = @interrupts_enabled

      # Whether the last instruction was EI, whose effect waits for one more instruction.
      def enabling_interrupts? = @enabling_interrupts

      # Whether the next step runs an instruction. A CPU that does not is halted, stopped or locked up.
      def running? = @running

      # Whether HALT put the CPU to rest until an interrupt (https://gbdev.io/pandocs/halt.html).
      def halted? = @halted

      # Whether STOP put the whole console to rest until a button is pressed
      # (https://gbdev.io/pandocs/Reducing_Power_Consumption.html).
      def stopped? = @stopped

      # Whether an undefined opcode stopped the CPU. On the hardware, only turning the console off gets it out of there
      # (https://gbdev.io/pandocs/CPU_Instruction_Set.html).
      def locked? = @locked

      # Whether a CPU at rest has something to wake up for: a pending interrupt if it is halted, even if it does not take
      # interrupts, or the end of the pause of a change of speed, and a button of a selected group if it is stopped.
      # Nothing wakes up one that is locked.
      def wakes_up?
        return @interrupts.pending != 0 || @speed_switch.pause_over? if @halted

        @stopped && @joypad.wire_low?
      end

      # The machine cycles have another length from now on, which the bus knows. The CPU only counts them.
      def speed_changed(double:)
        @dots_until_request_is_discarded =
          double ? DOTS_UNTIL_REQUEST_IS_DISCARDED_AT_DOUBLE_SPEED : DOTS_UNTIL_REQUEST_IS_DISCARDED
      end

      # The undefined opcode that locked the CPU up, or nil.
      def locking_opcode = @locked ? @locking_opcode : nil

      private

      def load_registers(registers)
        @accumulator = registers.accumulator
        @flags = Flags.new(registers.flags)
        @register_b = registers.register_b
        @register_c = registers.register_c
        @register_d = registers.register_d
        @register_e = registers.register_e
        @register_h = registers.register_h
        @register_l = registers.register_l
        @stack_pointer = registers.stack_pointer
        @program_counter = registers.program_counter
      end

      # The byte at the program counter, which then moves to the next one.
      def fetch_byte
        byte = @bus.read(@program_counter)
        @program_counter = (@program_counter + 1) & Bits::WORD_MASK # glossary: wrap-to-word

        byte
      end

      # The two bytes at the program counter, the low one first.
      def fetch_word
        low = fetch_byte
        high = fetch_byte

        (high << 8) | low # glossary: combine-bytes
      end

      # Waking up takes no time: the step does what it would have done with no HALT or STOP.
      def step_at_rest
        return @bus.rest unless wakes_up?

        @speed_switch.end_pause if @halted
        @halted = false
        @stopped = false
        @running = true
        resume_copies
        step
      end

      # A block that was about to be copied when the CPU went to rest is copied now. The CPU holds an opcode since then,
      # and runs it before it takes an interrupt.
      def resume_copies
        waited = @video_dma.waiting?
        @video_dma.cpu_wakes(@bus.next_access_dot)
        return unless @video_dma.requested?
        return make_way_for_copy unless waited

        if @interrupts_enabled
          @interrupts_enabled = false
          start_enabling_interrupts
        end
        @video_dma.run
      end

      # Takes 5 machine cycles. The interrupt is chosen between the two pushes, so the first may still change what is
      # pending, and the second may not (plans/06-interrupts-halt-and-serial.md, decision 3).
      def call_interrupt_handler
        @interrupts_enabled = false
        give_up_held_opcode if @opcode_held
        3.times { @bus.idle }
        push_byte(@program_counter >> 8) # glossary: high-byte
        source = @interrupts.highest_priority
        push_byte(@program_counter & Bits::BYTE_MASK) # glossary: low-byte

        @program_counter = @interrupts.acknowledge(source, @bus.elapsed_dots + @dots_until_request_is_discarded)
      end

      # The handler comes back to the byte before the program counter: the address of the opcode, or, after a HALT that
      # did not rest, HALT itself.
      def give_up_held_opcode
        @opcode_held = false
        @program_counter = (@program_counter - 1) & Bits::WORD_MASK # glossary: wrap-to-word
      end

      # EI. The next step does the rest.
      def start_enabling_interrupts
        @enabling_interrupts = true
      end

      # Happens before the instruction after EI runs, so a DI there still has the last word.
      def finish_enabling_interrupts
        @enabling_interrupts = false
        @interrupts_enabled = true
      end

      # DI.
      def disable_interrupts
        @interrupts_enabled = false
      end

      # With an interrupt already pending, there is nothing to wait for. If the CPU takes interrupts, which here means
      # that EI ran just before, the handler comes back to HALT itself. If it does not, HALT has a defect: the program
      # counter fails to move past the next byte, which is read twice (https://gbdev.io/pandocs/halt.html#halt-bug).
      #
      # Both are the same here: HALT reads the next opcode ahead, and the program counter stays on it.
      def halt
        @next_opcode_address = @program_counter
        @next_opcode = @bus.peek_next(@program_counter)
        return @opcode_held = true unless @interrupts.pending.zero?

        @halted = true
        rest(@bus.next_access_dot)
      end

      # The opcode was read ahead, but its machine cycle still passes.
      def run_held_opcode
        @opcode_held = false
        finish_enabling_interrupts if @enabling_interrupts
        @bus.idle
        execute(@next_opcode)
      end

      # The CPU stops running at this dot. If a copy was about to start, the CPU keeps the opcode that it read ahead.
      def rest(dot)
        @running = false
        @video_dma.cpu_rests(dot)
        @opcode_held = true if @video_dma.waiting?
      end

      # The byte after STOP is part of it, and has no effect. With an interrupt pending, STOP has only 1 byte, and that
      # one runs. The console does not stop if a button is already held: it halts, or, with an interrupt pending, does
      # nothing. If a program prepared a change of speed, and no button is held, the speed changes, and the console does
      # not stop (https://gbdev.io/pandocs/Reducing_Power_Consumption.html, the chart).
      def stop
        interrupt_pending = @interrupts.pending != 0
        @next_opcode_address = @program_counter
        @next_opcode = interrupt_pending ? @bus.peek_next(@program_counter) : fetch_byte
        return change_speed(pause: !interrupt_pending) if @speed_switch.armed? && !@joypad.wire_low?
        return if @joypad.wire_low? && interrupt_pending

        @joypad.wire_low? ? @halted = true : @stopped = true
        rest(@bus.elapsed_dots)
      end

      # What STOP does when a program prepared a change of speed. The CPU is at rest in the pause, as after HALT.
      def change_speed(pause:)
        @halted = pause
        rest(@bus.elapsed_dots) if pause
        @speed_switch.change(pause:)
      end

      def lock_up(opcode)
        @running = false
        @locked = true
        @locking_opcode = opcode
        @video_dma.cpu_rests(@bus.elapsed_dots)
      end
    end
  end
end

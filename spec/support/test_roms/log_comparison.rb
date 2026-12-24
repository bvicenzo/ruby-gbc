# frozen_string_literal: true

module TestRoms
  # Compares the CPU, instruction by instruction, with a reference log of Gameboy Doctor
  # (https://github.com/robert/gameboy-doctor). The emulator that made the logs differs from the hardware in two
  # registers that the ROMs read, so the console here has them as it did.
  class LogComparison
    # The register LY, always at the first line of VBlank, as Gameboy Doctor's README asks.
    class FixedLine
      ADDRESSES = [0xFF44].freeze
      LINE = 0x90

      def read(_address) = LINE

      def write(_address, _value) = nil
    end

    # The register IF with 0 in its 3 bits with no source. They are 1 on the hardware, as Mooneye's `if_ie_registers`
    # verified, and so they are in our console.
    class FlagsWithoutUnusedBits
      ADDRESSES = [Ruby::Gbc::InterruptController::INTERRUPT_FLAG].freeze

      def initialize(interrupts)
        @interrupts = interrupts
      end

      def read(address) = @interrupts.read(address) & Ruby::Gbc::InterruptController::SOURCES_MASK

      def write(address, value) = @interrupts.write(address, value)
    end

    HANDLER_ADDRESSES = Ruby::Gbc::InterruptController::HANDLER_ADDRESSES.values.freeze

    # `lines` is how many agree. The other two are those of the first that does not, or nil.
    Result = Data.define(:lines, :expected, :actual) do
      def match? = expected.nil?
    end

    # Each log is of one of Blargg's ROMs, both with the same number.
    def self.of(number, directory: DIRECTORY)
      individual_roms = File.join(directory, 'blargg/cpu_instrs/individual')
      name = Dir.children(individual_roms).find { |file| file.start_with?(format('%02d-', number)) }
      raise ArgumentError, "there is no log #{number}: they go from 1 to 11" unless name

      archive = ZipArchive.new(File.binread(File.join(directory, "gameboy-doctor/#{number}.zip")))

      new(rom_path: File.join(individual_roms, name), log: archive.lines_of("#{number}.log"))
    end

    # `log` is an enumerator of lines, because the largest has 550 MB.
    def initialize(rom_path:, log:)
      @console = Ruby::Gbc::Console.new(cartridge: Ruby::Gbc::Cartridge::Loader.from_file(rom_path))
      @console.bus.connect(FixedLine::ADDRESSES, FixedLine.new)
      @console.bus.connect(FlagsWithoutUnusedBits::ADDRESSES, FlagsWithoutUnusedBits.new(@console.interrupts))
      @tracer = Ruby::Gbc::Debug::Tracer.new(cpu: @console.cpu, bus: @console.bus)
      @log = log
    end

    # Stops at the first line that differs, at the end of the log, or after `limit` lines.
    def result(limit: Float::INFINITY)
      lines = 0
      @log.each do |expected|
        return Result.new(lines:, expected: nil, actual: nil) if lines >= limit

        actual = @tracer.line
        return Result.new(lines:, expected:, actual:) if actual != expected

        lines += 1
        run_to_next_line
      end

      Result.new(lines:, expected: nil, actual: nil)
    end

    private

    # The logs have no line for a CPU at rest. Nor for the first instruction of a handler, as if the call and that
    # instruction were one step.
    def run_to_next_line
      handler_called = step
      handler_called = step until @console.cpu.running?
      step if handler_called
    end

    # Runs one step, and tells whether it called a handler: it leaves the interrupts disabled and the program counter at
    # the address of one. DI also disables them, but the ROMs have none right before such an address.
    def step
      interrupts_were_enabled = @console.cpu.interrupts_enabled?
      @console.step

      interrupts_were_enabled && !@console.cpu.interrupts_enabled? &&
        HANDLER_ADDRESSES.include?(@console.cpu.program_counter)
    end
  end
end

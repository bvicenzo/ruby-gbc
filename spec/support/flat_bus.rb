# frozen_string_literal: true

# The memory that the sm83 cases assume (https://github.com/SingleStepTests/sm83): 64 KiB with no ranges and no devices.
# It takes the place of Ruby::Gbc::Bus under the CPU, and notes what the CPU does on each machine cycle.
class FlatBus
  READ = 'r-m'
  WRITE = '-wm'
  # The cases give these cycles an address and a value too, but what is on the wires then has no effect.
  IDLE_CYCLE = [nil, nil, '---'].freeze

  # `bytes` is the memory that was given or written, by address. `cycles` has the address, the value and the kind of
  # each machine cycle, as the cases do.
  attr_reader :bytes, :cycles

  def initialize(bytes)
    @bytes = bytes.dup
    @cycles = []
  end

  # A byte that nobody gave is zero. The CPU reading a wrong address shows in the cycles.
  def read(address)
    value = @bytes.fetch(address, 0)
    @cycles << [address, value, READ]

    value
  end

  def write(address, value)
    @bytes[address] = value
    @cycles << [address, value, WRITE]
  end

  def idle
    @cycles << IDLE_CYCLE
  end

  # On the wires, a CPU at rest looks like one that is busy inside.
  def rest = idle

  # What the CPU sees without a machine cycle, and so with no trace in the cycles.
  def peek_next(address) = @bytes.fetch(address, 0)

  def next_access_dot = elapsed_dots + Ruby::Gbc::Bus::DOTS_PER_MACHINE_CYCLE

  def elapsed_dots = @cycles.size * Ruby::Gbc::Bus::DOTS_PER_MACHINE_CYCLE
end

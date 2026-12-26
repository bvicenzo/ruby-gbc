# frozen_string_literal: true

# Compares the two ways to start a console: in the state that the boot ROM leaves, and by running a boot ROM to its end.
class BootComparison
  # Video RAM, and from OAM to the last register.
  ADDRESSES = [*0x8000..0x9FFF, *0xFE00..0xFF7F].freeze
  # DIV, STAT and LY depend on how long the boot ROM takes.
  OF_THE_TIME = [0xFF04, 0xFF41, 0xFF44].freeze
  BOOT_ROM_REGISTER = 0xFF50
  UNMAPPED = 0xFF

  def initialize(cartridge:, model:, boot_rom_path:)
    @unbooted = Ruby::Gbc::Console.new(cartridge:, model:)
    @booted = Ruby::Gbc::Console.new(cartridge:, model:, boot_rom: Ruby::Gbc::BootRom.from_file(boot_rom_path, model))
    @booted.step until @booted.bus.peek(BOOT_ROM_REGISTER) == UNMAPPED
  end

  # The registers of the CPU, without and with the boot ROM.
  def cpu_registers = [@unbooted, @booted].map { |console| console.cpu.registers }

  # The addresses that do not read the same, but for those of the time.
  def differences
    (ADDRESSES - OF_THE_TIME).reject { |address| @booted.bus.peek(address) == @unbooted.bus.peek(address) }
  end
end

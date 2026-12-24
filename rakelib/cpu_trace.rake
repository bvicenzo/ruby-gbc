# frozen_string_literal: true

require_relative 'requested_rom'

namespace :cpu do
  usage = "bundle exec rake cpu:trace ROM='roms/game.gb' COUNT=10"

  desc "Print the state of the CPU before each of the first instructions of a ROM: #{usage}"
  task :trace do
    count = Integer(ENV.fetch('COUNT', '10'), exception: false)
    abort "COUNT is how many instructions to print, from 1 on: #{usage}" unless count&.positive?

    RequestedRom.open(usage:) do |_path, cartridge|
      bus = Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge))
      cpu = Ruby::Gbc::Cpu.new(bus:, registers: Ruby::Gbc::Dmg.registers_after_boot(cartridge.header))
      tracer = Ruby::Gbc::Debug::Tracer.new(cpu:, bus:)

      count.times do
        break warn('No more lines: the CPU is at rest, and runs nothing.') unless cpu.running?

        puts tracer.line
        cpu.step
      end
    end
  end
end

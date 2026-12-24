# frozen_string_literal: true

module Ruby
  module Gbc
    # The original Game Boy: what is particular to this model, of revision DMG-CPU C (docs/architecture.md, Models).
    module Dmg
      # When the checksum of the header is not $00. The boot ROM checks it with a sum, which leaves these flags behind.
      FLAGS_AFTER_BOOT = Cpu::Flags::ZERO_FLAG | Cpu::Flags::HALF_CARRY_FLAG | Cpu::Flags::CARRY_FLAG
      # A sum of zeros carries nothing.
      FLAGS_AFTER_BOOT_WITH_ZERO_CHECKSUM = Cpu::Flags::ZERO_FLAG

      # What the boot ROM leaves in the CPU when it hands over to the game
      # (https://gbdev.io/pandocs/Power_Up_Sequence.html#cpu-registers, the column DMG).
      def self.registers_after_boot(header)
        Cpu::Registers.new(
          accumulator: 0x01,
          flags: header.checksum.zero? ? FLAGS_AFTER_BOOT_WITH_ZERO_CHECKSUM : FLAGS_AFTER_BOOT,
          register_b: 0x00,
          register_c: 0x13,
          register_d: 0x00,
          register_e: 0xD8,
          register_h: 0x01,
          register_l: 0x4D,
          stack_pointer: 0xFFFE,
          program_counter: 0x0100
        )
      end
    end
  end
end

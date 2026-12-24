# frozen_string_literal: true

module Ruby
  module Gbc
    # The original Game Boy: what is particular to this model, of revision DMG-CPU C (docs/architecture.md, Boot and
    # revisions).
    module Dmg
      # The boot ROM ends inside a VBlank, whose interrupt nobody answered: IF is $E1
      # (https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers).
      INTERRUPTS_REQUESTED_AFTER_BOOT = InterruptController::VBLANK

      # The system counter when the console hands over to the game. TCAGBD 5.1 gives $ABCC, one machine cycle more,
      # because it counts from the fetch of the first instruction, which the CPU does during the last one of the boot ROM
      # (https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf). Here that fetch still has to come. The
      # ROM that judges it: https://github.com/Gekkio/mooneye-test-suite/blob/main/acceptance/boot_div-dmgABCmgb.s
      SYSTEM_COUNTER_AFTER_BOOT = 0xABC8

      # What the boot ROM leaves in the CPU when it hands over to the game
      # (https://gbdev.io/pandocs/Power_Up_Sequence.html#cpu-registers, the column DMG).
      def self.registers_after_boot(header)
        Cpu::Registers.new(
          accumulator: 0x01,
          flags: flags_after_boot(header.checksum),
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

      # The last sum of the boot ROM adds the checksum to what makes it $00, or the console would not start the game
      # (https://gbdev.gg8.se/wiki/articles/Gameboy_Bootstrap_ROM, $00F9). So it carries out of the low 4 bits when the
      # checksum has any of them on, and out of the byte when it has any bit on.
      def self.flags_after_boot(checksum)
        flags = Cpu::Flags.new
        flags.zero = true
        flags.half_carry = checksum.anybits?(Bits::LOW_NIBBLE_MASK)
        flags.carry = checksum.positive?

        flags.to_byte
      end
      private_class_method :flags_after_boot
    end
  end
end

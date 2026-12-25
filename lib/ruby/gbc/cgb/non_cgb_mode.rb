# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # The Color with a game of the original. Most of what it has more is out of reach
      # (https://gbdev.io/pandocs/CGB_Registers.html#unlocking-enhancements--compatibility-mode), but it is still
      # another console. Its colours come with plan 27.
      module NonCgbMode
        include Hardware

        # TCAGBD 5.1 gives $267C (https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf). Mooneye's
        # `boot_div-cgbABCDE` wants one machine cycle less than what the other models would make of it
        # (https://github.com/Gekkio/mooneye-test-suite/blob/main/misc/boot_div-cgbABCDE.s).
        SYSTEM_COUNTER_AFTER_BOOT = 0x2674

        # Nothing measures it, so we take the position of CGB Mode, and what the system counter goes on more until here.
        PICTURE_AFTER_BOOT = Ppu::State.new(
          position: Cgb::PICTURE_AFTER_BOOT.position + SYSTEM_COUNTER_AFTER_BOOT - Cgb::SYSTEM_COUNTER_AFTER_BOOT,
          registers: PICTURE_REGISTERS_AFTER_BOOT
        )

        SERIAL_CONTROL_BITS = Dmg::SERIAL_CONTROL_BITS
        SERIAL_CONTROL_AFTER_BOOT = Dmg::SERIAL_CONTROL_AFTER_BOOT

        # What the boot ROM leaves in the CPU (https://gbdev.io/pandocs/Power_Up_Sequence.html#cpu-registers, the column
        # CGB (DMG mode)). In the games of Nintendo B has the sum of the title, and H and L may depend on it; that sum
        # comes with plan 27.
        def self.registers_after_boot(_header)
          Cpu::Registers.new(
            accumulator: 0x11,
            flags: 0x80,
            register_b: 0x00,
            register_c: 0x00,
            register_d: 0x00,
            register_e: 0x08,
            register_h: 0x00,
            register_l: 0x7C,
            stack_pointer: 0xFFFE,
            program_counter: 0x0100
          )
        end

        def self.video_memory_after_boot(rom) = Cgb.video_memory_after_boot(rom)

        def self.renderer(...) = Cgb.renderer(...)

        def self.frame_timing(...) = Cgb.frame_timing(...)

        def self.stat_interrupt(...) = Cgb.stat_interrupt(...)

        def self.sound_after_boot(...) = Cgb.sound_after_boot(...)

        # VBK reads $FE, with no bank to choose, and the others that are missing read $FF, as any address with no
        # register (https://gbdev.io/pandocs/CGB_Registers.html#ff4f--vbk-cgb-mode-only-vram-bank).
        def self.own_registers(**)
          {
            VIDEO_MEMORY_BANK => Register.new(writable: 0, unused: 0xFE),
            **Hardware.sound_levels,
            **UndocumentedRegisters.in_non_cgb_mode
          }
        end
      end
    end
  end
end

# frozen_string_literal: true

module Ruby
  module Gbc
    # The Game Boy Color, of revision CPU CGB E, with a game made for it: CGB Mode. `Cgb::NonCgbMode` is the same
    # console with a game of the original
    # (https://gbdev.io/pandocs/CGB_Registers.html#unlocking-enhancements--compatibility-mode). Both answer the same
    # names as `Dmg` (docs/architecture.md, Models).
    module Cgb
      # What the console is, and what its boot ROM leaves, in either mode.
      module Hardware
        # IF is $E1 (https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers).
        INTERRUPTS_REQUESTED_AFTER_BOOT = InterruptController::VBLANK

        # Work RAM has 8 banks and video RAM 2 (https://gbdev.io/pandocs/CGB_Registers.html).
        WORK_RAM_BANKS = 8
        VIDEO_MEMORY_BANKS = 2

        # In bytes, with the 256 between its two parts, which nobody sees
        # (https://gbdev.io/pandocs/Power_Up_Sequence.html).
        BOOT_ROM_SIZE = 0x900

        # A CPU at rest looks at the interrupts at the end of each machine cycle. SameBoy does the same (`halt` in
        # https://github.com/LIJI32/SameBoy/blob/master/Core/sm83_cpu.c), and Gambatte's `halt` judges it.
        DOTS_UNTIL_LOOK_AT_REST = 0

        # The addresses after OAM give the high 4 bits of the low byte of the address, twice
        # (https://gbdev.io/pandocs/Memory_Map.html#fea0feff-range).
        AREA_AFTER_OBJECT_MEMORY = Array
          .new(Ppu::ObjectMemory::AREA_AFTER_SIZE) { |place| ((Ppu::ObjectMemory::SIZE + place) >> 4) * 0x11 }
          .freeze

        # https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers
        OAM_DMA_PAGE_AFTER_BOOT = 0x00

        # Mooneye's `boot_hwio-C` expects JOYP to be $FF, with no group of buttons selected
        # (https://github.com/Gekkio/mooneye-test-suite/blob/main/misc/boot_hwio-C.s). Pan Docs has $C7 or $CF.
        JOYPAD_SELECTION_AFTER_BOOT = Joypad::SELECTION_MASK

        # As on the DMG (https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers).
        PICTURE_REGISTERS_AFTER_BOOT = Dmg::PICTURE_AFTER_BOOT.registers

        # PCM12 and PCM34, in both modes.
        def self.sound_levels(apu)
          sound_levels = SoundLevels.new(apu)

          SoundLevels::ADDRESSES.to_h { |address| [address, sound_levels] }
        end
      end
      include Hardware

      # TCAGBD 5.1 gives $1EA0 (https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf). As on the DMG,
      # we count from after the fetch of the first instruction. Gambatte's `div/start_inc_1` and `_2` agree
      # (https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests/div).
      SYSTEM_COUNTER_AFTER_BOOT = 0x1E9C

      # No document says where the picture is then. This is the only dot, of three lines around it, with which the ten
      # ROMs for the Color in Gambatte's `display_startstate` pass
      # (https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests/display_startstate).
      PICTURE_AFTER_BOOT = Ppu::State.new(
        position: (Ppu::FrameTiming::VISIBLE_LINES * Ppu::FrameTiming::DOTS_PER_LINE) + 164,
        registers: PICTURE_REGISTERS_AFTER_BOOT
      )

      # The bits of SC, one more than on the DMG (https://gbdev.io/pandocs/Serial_Data_Transfer_(Link_Cable).html), and
      # those that the boot ROM leaves on (https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers).
      SERIAL_CONTROL_BITS = Serial::TRANSFER_ENABLE | Serial::CLOCK_SPEED | Serial::CLOCK_SELECT
      SERIAL_CONTROL_AFTER_BOOT = Serial::CLOCK_SPEED | Serial::CLOCK_SELECT

      # The register SYS, with which the boot ROM chooses the mode of the game, by the header
      # (https://gbdev.io/pandocs/CGB_Registers.html#ff4c--sys-cgb-mode-only-cpu-mode-select). The bit 2 is Non-CGB Mode.
      # What the bit 3 does is not well known, and for SameBoy it takes the CGB Mode away too (GB_IO_KEY0,
      # https://github.com/LIJI32/SameBoy/blob/master/Core/memory.c).
      MODE = 0xFF4C
      NON_CGB_MODE_BITS = 0b0000_1100

      # The register SPD (https://gbdev.io/pandocs/CGB_Registers.html#ff4d--spd-cgb-mode-only-prepare-speed-switch).
      SPEED = 0xFF4D
      VIDEO_MEMORY_BANK = 0xFF4F
      # RP. Its bit 1 says that no signal comes, with a 1: there is nobody at the other end, and we do not see our own
      # signal (docs/architecture.md, Known gaps).
      INFRARED = 0xFF56
      INFRARED_CONTROL_BITS = 0b1100_0001
      # The registers of the palettes: BGPI, BGPD, OBPI and OBPD
      # (https://gbdev.io/pandocs/Palettes.html#lcd-color-palettes-cgb-only).
      BACKGROUND_COLOUR_INDEX = 0xFF68
      BACKGROUND_COLOUR = 0xFF69
      OBJECT_COLOUR_INDEX = 0xFF6A
      OBJECT_COLOUR = 0xFF6B
      OBJECT_PRIORITY = 0xFF6C
      OBJECT_PRIORITY_BIT = Bits::BIT_0
      WORK_RAM_BANK = 0xFF70
      WORK_RAM_BANK_BITS = 0b0000_0111

      # What the boot ROM leaves in the CPU (https://gbdev.io/pandocs/Power_Up_Sequence.html#cpu-registers, the column
      # CGB). It does not depend on the header.
      def self.registers_after_boot(_header)
        Cpu::Registers.new(
          accumulator: 0x11,
          flags: 0x80,
          register_b: 0x00,
          register_c: 0x00,
          register_d: 0xFF,
          register_e: 0x56,
          register_h: 0x00,
          register_l: 0x0D,
          stack_pointer: 0xFFFE,
          program_counter: 0x0100
        )
      end

      # The tiles of the logo and of the ®, as on the DMG, but on no screen
      # (https://gbdev.io/pandocs/Power_Up_Sequence.html). SameBoy's boot ROM leaves the same bytes.
      def self.video_memory_after_boot(cartridge) = Dmg::BootLogo.tiles(cartridge.rom)

      # The one of the screen with the LCD off. It is the only one that is the same in every game: the others are in the
      # memories of the palettes.
      WHITE = 0x7FFF

      # A game of the Color chooses its own colours, and nobody else does.
      def self.picture(_header, _colours) = Ppu::Picture.new(shades: [WHITE] * Ppu::Picture::COLOURS_PER_PALETTE)

      # Draws the picture that is in the two memories, in CGB mode.
      def self.renderer(video_bytes:, object_bytes:, picture:)
        fetcher = BackgroundFetcher.new(video_bytes)
        object_line = ObjectLine.new
        mixer = PixelMixer.new(picture:, object_line:)

        Renderer.new(
          queue: ColourPixelQueue.new(fetcher, mixer),
          object_search: Ppu::ObjectSearch.new(object_bytes),
          object_reader: ColourObjectReader.new(video_bytes:, object_bytes:, line: object_line, fetcher:),
          window: WindowPosition.new,
          mixer:
        )
      end

      def self.frame_timing(**) = FrameTiming.new(**)

      def self.stat_interrupt(**) = StatInterrupt.new(**)

      # What `STOP` may do besides stopping the console. The parts of the PPU follow the speed because it changes the
      # dots in which the CPU looks at them.
      def self.speed_switch(cpu:, ppu:, oam_dma:, video_dma:, **)
        followers = [cpu, oam_dma, video_dma, ppu.timing, ppu.renderer, ppu.stat]
        picture = PausedPicture.new(timing: ppu.timing, renderer: ppu.renderer)

        SpeedSwitch.new(followers:, picture:, **)
      end

      # The DMA that copies to video RAM. The PPU's clock tells it when the LCD goes on and off.
      def self.video_dma(bus:, interrupts:, ppu:, oam_dma:)
        copier = BlockCopier.new(bus:, video_memory: ppu.video_memory, oam_dma:)
        video_dma = VideoDma.new(bus:, interrupts:, timing: ppu.timing, copier:)
        ppu.timing.video_dma = video_dma

        video_dma
      end

      def self.oam_dma(**) = OamDma.new(page: OAM_DMA_PAGE_AFTER_BOOT, **)

      # Where the sound is after the boot. No document says it. Of the dots in which the CPU may look, these are the only
      # numbers with which the ROMs `ch1_init_pos_*` and `ch2_init_env_counter_timing_*` of Gambatte all pass. They are
      # for the revision C, so they were tried with its rule for how a note starts (plan 31, decision 5).
      SOUND_POSITION_AFTER_BOOT = { sequencer_step: 0, wave_step: 6, dots_to_wave_step: 152 }.freeze

      # The wave of the third channel, which the boot ROM fills and that of the DMG does not
      # (https://gbdev.gg8.se/wiki/articles/Gameboy_sound_hardware, Power Control). R-Type plays it as it is.
      WAVE_AFTER_BOOT = Apu::WAVE_RAM_ADDRESSES.zip([0x00, 0xFF].cycle).to_h.freeze

      # What the boot ROM writes to the sound: the wave, and the same as that of the DMG.
      SOUND_REGISTERS_AFTER_BOOT = { **WAVE_AFTER_BOOT, **Dmg::SOUND_REGISTERS_AFTER_BOOT }.freeze

      def self.sound_after_boot(clock:, system_counter:)
        Apu
          .new(clock:, system_counter:, registers: SOUND_REGISTERS_AFTER_BOOT, channels: Sound::CHANNELS)
          .tap { |apu| apu.go_on_from(**SOUND_POSITION_AFTER_BOOT) }
      end

      # With the power of the sound off.
      def self.sound_when_turned_on(clock:, system_counter:)
        Apu.new(clock:, system_counter:, registers: {}, channels: Sound::CHANNELS)
      end

      # The boot ROM runs in CGB Mode, and so in this model.
      def self.when_turned_on = self

      # SYS, by its address. It is locked when the boot ROM ends.
      def self.boot_registers = { MODE => Register.new(writable: Bits::BYTE_MASK) }

      # The model that runs the game, by what the boot ROM left in those registers.
      def self.mode_chosen_in(boot_registers)
        boot_registers.fetch(MODE).read(MODE).anybits?(NON_CGB_MODE_BITS) ? NonCgbMode : self
      end

      # The devices of the I/O registers that the original does not have, by address
      # (https://gbdev.io/pandocs/CGB_Registers.html). SYS is not among them: only the boot ROM can use it.
      def self.own_registers(bus:, ppu:, apu:, speed_switch:, video_dma:)
        {
          **palette_registers(bus, ppu),
          SPEED => speed_switch,
          **VideoDma::ADDRESSES.to_h { |address| [address, video_dma] },
          VIDEO_MEMORY_BANK => video_memory_bank_register(bus, ppu),
          INFRARED => Register.new(writable: INFRARED_CONTROL_BITS),
          OBJECT_PRIORITY => Register.new(writable: OBJECT_PRIORITY_BIT),
          WORK_RAM_BANK => Register.new(writable: WORK_RAM_BANK_BITS) { |bank| bus.select_work_ram_bank(bank) },
          **Hardware.sound_levels(apu),
          **UndocumentedRegisters.in_cgb_mode
        }
      end

      def self.video_memory_bank_register(bus, ppu)
        Register.new(writable: Bits::BIT_0) do |bank|
          ppu.video_memory.select_bank(bank)
          bus.bank_changed
        end
      end
      private_class_method :video_memory_bank_register

      # The two palette memories, each with its index at an address and its bytes at the next.
      def self.palette_registers(bus, ppu)
        parts = { clock: bus, timing: ppu.timing }
        renderer = ppu.renderer
        background = PaletteMemory.new(**parts, index_address: BACKGROUND_COLOUR_INDEX, first_byte: 0xFF) do |*change|
          renderer.change_background_colour(*change)
        end
        objects = PaletteMemory.new(**parts, index_address: OBJECT_COLOUR_INDEX, first_byte: 0x00) do |*change|
          renderer.change_object_colour(*change)
        end

        {
          BACKGROUND_COLOUR_INDEX => background,
          BACKGROUND_COLOUR => background,
          OBJECT_COLOUR_INDEX => objects,
          OBJECT_COLOUR => objects
        }
      end
      private_class_method :palette_registers
    end
  end
end

require_relative 'cgb/background_fetcher'
require_relative 'cgb/frame_timing'
require_relative 'cgb/stat_interrupt'
require_relative 'cgb/object_line'
require_relative 'cgb/object_reader'
require_relative 'cgb/colour_object_reader'
require_relative 'cgb/palette_memory'
require_relative 'cgb/pixel_queue'
require_relative 'cgb/colour_pixel_queue'
require_relative 'cgb/pixel_mixer'
require_relative 'cgb/window_position'
require_relative 'cgb/renderer'
require_relative 'cgb/register'
require_relative 'cgb/sound_levels'
require_relative 'cgb/sound'
require_relative 'cgb/oam_dma'
require_relative 'cgb/undocumented_registers'
require_relative 'cgb/paused_picture'
require_relative 'cgb/block_copier'
require_relative 'cgb/video_dma'
require_relative 'cgb/speed_switch'
require_relative 'cgb/compatibility_palettes'
require_relative 'cgb/non_cgb_mode'

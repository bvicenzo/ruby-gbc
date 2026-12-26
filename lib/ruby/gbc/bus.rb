# frozen_string_literal: true

module Ruby
  module Gbc
    # What the CPU talks to. It decides who answers at each of the 65 536 addresses, by the ranges of
    # https://gbdev.io/pandocs/Memory_Map.html, and holds the console's own memories: work RAM and high RAM.
    #
    # It also keeps the time. Every machine cycle of the CPU is a `read`, a `write` or an `idle`, so counting them tells
    # what time it is (docs/architecture.md, Clock model). The clock advances before the access, which therefore falls
    # at the end of its cycle. On the bus of the cartridge and of work RAM, the hardware reads in the last quarter of
    # the cycle and writes in its second half (https://gekkio.fi/files/gb-docs/gbctr.pdf, figures C.9 and C.10). We
    # assume the same for the registers, which the figures do not show.
    class Bus
      # The console draws a dot at each tick of a clock of 4.194304 MHz
      # (https://gbdev.io/pandocs/Specifications.html).
      DOTS_PER_SECOND = 4_194_304

      # In normal speed (https://gbdev.io/pandocs/Rendering.html).
      DOTS_PER_MACHINE_CYCLE = 4
      # https://gbdev.io/pandocs/CGB_Registers.html#ff4d--spd-cgb-mode-only-prepare-speed-switch
      DOTS_PER_MACHINE_CYCLE_AT_DOUBLE_SPEED = 2

      # The 3 high bits of an address say in which of the 8 blocks of 8 KiB it is.
      BLOCK_ADDRESS_WIDTH = 13

      WORK_RAM_BANK_SIZE = 4 * KIBIBYTE
      # Work RAM is seen through windows of the size of a bank.
      WINDOW_ADDRESS_WIDTH = 12
      WINDOW_ADDRESS_MASK = 0x0FFF
      WINDOW_NUMBER_MASK = 0b11
      # Where the windows at $C000, $D000, $E000 and $F000 start in work RAM. The last two are the echo.
      WORK_RAM_WINDOW_OFFSETS = [0x0000, 0x1000, 0x0000, 0x1000].freeze
      # The windows whose bank may change, at $D000 and $F000.
      SWITCHABLE_WINDOWS = [1, 3].freeze

      OBJECT_MEMORY_START = 0xFE00
      REGISTERS_START = 0xFF00
      HIGH_RAM_START = 0xFF80
      INTERRUPT_ENABLE = 0xFFFF
      HIGH_RAM_ADDRESSES = (HIGH_RAM_START...INTERRUPT_ENABLE)
      # Each has an entry in the table of devices. Those of high RAM, in the middle, are never used.
      DEVICE_TABLE_ADDRESSES = (REGISTERS_START..INTERRUPT_ENABLE)

      # The time since the bus was built, in dots.
      attr_reader :elapsed_dots

      # How long an access takes at the speed that the CPU has.
      attr_reader :dots_per_machine_cycle

      # What answers at the addresses of the cartridge: its mapper, or what stands in front of it.
      attr_writer :mapper

      # The RAM starts with zeros, so that runs are reproducible. On the hardware it is random
      # (https://gbdev.io/pandocs/Power_Up_Sequence.html).
      def initialize(mapper:, work_ram_banks: Dmg::WORK_RAM_BANKS)
        @elapsed_dots = 0
        @dots_per_machine_cycle = DOTS_PER_MACHINE_CYCLE
        @mapper = mapper
        @work_ram = Array.new(work_ram_banks * WORK_RAM_BANK_SIZE, 0)
        @work_ram_window_offsets = WORK_RAM_WINDOW_OFFSETS.dup
        @high_ram = Array.new(HIGH_RAM_ADDRESSES.size, 0)
        @unmapped = Unmapped.new
        @video_memory = @unmapped
        @object_memory = @unmapped
        @oam_dma = nil
        @shared = false
        @devices = Array.new(DEVICE_TABLE_ADDRESSES.size, @unmapped)
      end

      # Makes a device answer at some addresses, each an I/O register or the interrupt enable register. The device
      # answers `read(address)` and `write(address, value)`.
      def connect(addresses, device)
        ensure_registers(addresses)
        addresses.each { |address| @devices[address - REGISTERS_START] = device }
      end

      # From now on nobody answers at these addresses.
      def disconnect(addresses) = connect(addresses, @unmapped)

      # The two memories that the picture is made of, which belong to the PPU. Object memory also answers for the area
      # after it. Each answers `read(address)` and `write(address, value)`.
      def connect_picture_memories(video_memory:, object_memory:)
        @video_memory = video_memory
        @object_memory = object_memory
      end

      # Chooses the bank that is seen from $D000 on, and in its echo. Bank 0 is always at $C000, and bank 1 takes its place
      # here (https://gbdev.io/pandocs/CGB_Registers.html#ff70--wbk-cgb-mode-only-wram-bank).
      def select_work_ram_bank(bank)
        offset = [bank, 1].max * WORK_RAM_BANK_SIZE
        SWITCHABLE_WINDOWS.each { |window| @work_ram_window_offsets[window] = offset }
        bank_changed
      end

      # Another bank of a memory is there now, and the OAM DMA may be copying from it.
      def bank_changed = @oam_dma&.source_changed

      # From now on, and until it ends, the OAM DMA uses the memories too, and may get in the way of the CPU.
      def share_with(oam_dma)
        @oam_dma = oam_dma
        @shared = true
      end

      # The CPU has another speed from now on.
      def speed_changed(double:)
        @dots_per_machine_cycle = double ? DOTS_PER_MACHINE_CYCLE_AT_DOUBLE_SPEED : DOTS_PER_MACHINE_CYCLE
      end

      # Some dots pass that are part of no machine cycle.
      def skip(dots)
        @elapsed_dots += dots
      end

      # When the next access of the CPU ends.
      def next_access_dot = @elapsed_dots + @dots_per_machine_cycle

      # A machine cycle in which the CPU does not access memory, because it is busy inside.
      def idle
        @elapsed_dots += @dots_per_machine_cycle
        @oam_dma.catch_up(@elapsed_dots) if @shared
      end

      # A machine cycle of a CPU at rest.
      def rest
        @elapsed_dots += @dots_per_machine_cycle
        @oam_dma.wait(@dots_per_machine_cycle) if @shared
      end

      # As many machine cycles of a CPU at rest as it takes to reach a time, given in dots.
      def idle_until(dot)
        machine_cycles = (dot - @elapsed_dots).ceildiv(@dots_per_machine_cycle)
        return unless machine_cycles.positive?

        dots = machine_cycles * @dots_per_machine_cycle
        @elapsed_dots += dots
        @oam_dma.wait(dots) if @shared
      end

      # The byte at an address, from $0000 to $FFFF. Takes one machine cycle.
      #
      # The blocks are literal numbers, here and in `write`, because Ruby jumps straight to the branch of a literal,
      # while it would compare the block with named constants one by one.
      def read(address)
        @elapsed_dots += @dots_per_machine_cycle
        return read_shared(address) if @shared

        case address >> BLOCK_ADDRESS_WIDTH # glossary: block-number
        when 0, 1, 2, 3 then @mapper.read_rom(address) # $0000-$7FFF
        when 4 then @video_memory.read(address)        # $8000-$9FFF
        when 5 then @mapper.read_ram(address)          # $A000-$BFFF
        when 6 then read_work_ram(address)             # $C000-$DFFF
        else read_last_block(address)                  # $E000-$FFFF
        end
      end

      # The byte that `read` would give now, with no time passing, for whoever looks at the console from outside. Between
      # two instructions of a `Console`, the timer, the serial port and IF are already one machine cycle ahead of it
      # (docs/architecture.md, Clock model). Looking changes nothing in an OAM DMA, nor what the bus knows about it.
      def peek(address)
        shared = @shared
        return @oam_dma.byte_in_conflict(address, @elapsed_dots) if shared && @oam_dma.conflict?(address, @elapsed_dots)

        byte = read_alone(address)
        @shared = shared

        byte
      end

      # The same for the next access: the byte that `read` would give if the CPU used it now. It is for the CPU, so an OAM
      # DMA gets there first, as in `read`.
      def peek_next(address)
        @elapsed_dots += @dots_per_machine_cycle
        @oam_dma.catch_up(@elapsed_dots) if @shared
        byte = peek(address)
        @elapsed_dots -= @dots_per_machine_cycle

        byte
      end

      # Puts a byte, from $00 to $FF, at an address, from $0000 to $FFFF. Takes one machine cycle.
      def write(address, value)
        @elapsed_dots += @dots_per_machine_cycle
        return write_shared(address, value) if @shared

        case address >> BLOCK_ADDRESS_WIDTH # glossary: block-number
        when 0, 1, 2, 3 then @mapper.write_rom(address, value) # $0000-$7FFF
        when 4 then @video_memory.write(address, value)        # $8000-$9FFF
        when 5 then @mapper.write_ram(address, value)          # $A000-$BFFF
        when 6 then write_work_ram(address, value)             # $C000-$DFFF
        else write_last_block(address, value)                  # $E000-$FFFF
        end
      end

      # The byte that the OAM DMA finds at an address, with no time passing and no locks. It never sees OAM, the
      # registers nor high RAM: for it, the echo of work RAM goes on up to $FFFF.
      def source_byte(address)
        case address >> BLOCK_ADDRESS_WIDTH # glossary: block-number
        when 0, 1, 2, 3 then @mapper.read_rom(address) # $0000-$7FFF
        when 4 then @video_memory.source_byte(address) # $8000-$9FFF
        when 5 then @mapper.read_ram(address)          # $A000-$BFFF
        else read_work_ram(address)                    # $C000-$FFFF
        end
      end

      # A write to work RAM, or to its echo, that nobody gets in the way of.
      def write_work_ram(address, value)
        window = (address >> WINDOW_ADDRESS_WIDTH) & WINDOW_NUMBER_MASK # glossary: block-number

        @work_ram[@work_ram_window_offsets[window] + (address & WINDOW_ADDRESS_MASK)] = value # glossary: low-bits
      end

      private

      # An access while the OAM DMA runs. The access itself may start another DMA.
      def read_shared(address)
        @oam_dma.catch_up(@elapsed_dots)
        conflict = @oam_dma.conflict?(address, @elapsed_dots)
        byte = conflict ? @oam_dma.read_in_conflict(address, @elapsed_dots) : read_alone(address)
        @shared = @oam_dma.running?(@elapsed_dots)

        byte
      end

      def write_shared(address, value)
        @oam_dma.catch_up(@elapsed_dots)
        conflict = @oam_dma.conflict?(address, @elapsed_dots)
        conflict ? @oam_dma.write_in_conflict(address, value, @elapsed_dots) : write_alone(address, value)
        @shared = @oam_dma.running?(@elapsed_dots)
      end

      # The access as it always is, as if there were no DMA. Its machine cycle ends at the present, so the clock goes back
      # first.
      def read_alone(address)
        @shared = false
        @elapsed_dots -= @dots_per_machine_cycle
        read(address)
      end

      def write_alone(address, value)
        @shared = false
        @elapsed_dots -= @dots_per_machine_cycle
        write(address, value)
      end

      def ensure_registers(addresses)
        refused_address = addresses.find { |address| !register?(address) }
        return unless refused_address

        raise ArgumentError, format('no device can answer at $%04X', refused_address)
      end

      def register?(address) = DEVICE_TABLE_ADDRESSES.cover?(address) && !HIGH_RAM_ADDRESSES.cover?(address)

      # Also reads the echo.
      def read_work_ram(address)
        window = (address >> WINDOW_ADDRESS_WIDTH) & WINDOW_NUMBER_MASK # glossary: block-number

        @work_ram[@work_ram_window_offsets[window] + (address & WINDOW_ADDRESS_MASK)] # glossary: low-bits
      end

      # Four ranges share the last 8 KiB: the echo, object memory with the area after it, the registers and high RAM.
      # The interrupt enable register is alone after high RAM.
      def read_last_block(address)
        if address >= HIGH_RAM_START && address < INTERRUPT_ENABLE
          @high_ram[address - HIGH_RAM_START]
        elsif address >= REGISTERS_START
          @devices[address - REGISTERS_START].read(address)
        elsif address >= OBJECT_MEMORY_START
          @object_memory.read(address)
        else
          read_work_ram(address)
        end
      end

      def write_last_block(address, value)
        if address >= HIGH_RAM_START && address < INTERRUPT_ENABLE
          @high_ram[address - HIGH_RAM_START] = value
        elsif address >= REGISTERS_START
          @devices[address - REGISTERS_START].write(address, value)
        elsif address >= OBJECT_MEMORY_START
          @object_memory.write(address, value)
        else
          write_work_ram(address, value)
        end
      end
    end
  end
end

require_relative 'bus/unmapped'

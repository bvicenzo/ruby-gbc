# frozen_string_literal: true

module Ruby
  module Gbc
    # Fills the table of the objects, OAM, with 160 bytes of another memory, one in each machine cycle, with no help
    # from the CPU (https://gbdev.io/pandocs/OAM_DMA_Transfer.html). A program starts it with a write to $FF46.
    #
    # While it runs, it uses the wires of the memory that it reads. The CPU goes on, but an access to a memory on the
    # same wires is a conflict, and never gets there: a read gives the byte that is being copied, and a write spoils it.
    # So a program waits in high RAM, which has wires of its own. The bus asks this object about each access until the
    # DMA ends. Plan 13 has the table of what happens in each machine cycle.
    class OamDma
      ADDRESSES = [0xFF46].freeze

      DOTS_PER_BYTE = Bus::DOTS_PER_MACHINE_CYCLE
      # The machine cycle after the write, in which nothing is copied.
      DELAY = DOTS_PER_BYTE
      SIZE = Ppu::ObjectMemory::SIZE
      DOTS = SIZE * DOTS_PER_BYTE

      # The register has the high byte of the address.
      PAGE_SHIFT = 8
      WORK_RAM_START = 0xC000

      # `object_memory` gets the bytes. `model` says what the register has when the console starts, and which memories
      # are on the same wires.
      def initialize(bus:, object_memory:, model:)
        @bus = bus
        @object_memory = object_memory
        @page = model::OAM_DMA_PAGE_AFTER_BOOT
        @wires = model::OAM_DMA_WIRES
        @source = 0
        @start = 0
        @end = 0
        @next_start = 0
        @starting = false
        @rested_until = 0
      end

      def read(_address) = @page

      # If a DMA is running, it goes on for one more machine cycle, but already with the new source.
      def write(_address, value)
        dot = @bus.elapsed_dots
        @page = value
        @source = value << PAGE_SHIFT
        copy_from(place_at(dot) + 1, dot) if dot < @end
        @next_start = dot + DELAY
        @starting = true
        @object_memory.start_transfer(@next_start, @next_start + DOTS)
        @bus.share_with(self)
      end

      # A machine cycle of the CPU is about to end at this dot, so the copy starts now if its time has come.
      def catch_up(dot)
        start_copy if @starting && dot > @next_start
      end

      # Whether the bus has to ask about the accesses after this dot.
      def running?(dot) = @starting || dot < @end

      # Whether an access that ends at this dot is a conflict: it is on the wires of the source. OAM, the registers and
      # high RAM are on none.
      def conflict?(address, dot)
        return false if address >= Bus::OBJECT_MEMORY_START || dot > @end

        wires_of(address) == wires_of(@source)
      end

      # What the CPU reads in a conflict.
      def copied_byte(dot) = @object_memory.transferred(place_at(dot))

      # What a write of the CPU does in a conflict: its byte goes to OAM. Work RAM is still giving its own at the same
      # time, and only the bits that are on in both stay on. Gambatte's ROMs show it (plan 13, decision 2).
      def spoil(dot, value)
        place = place_at(dot)
        value &= @object_memory.transferred(place) if @source >= WORK_RAM_START # glossary: bits-off

        @object_memory.prepare_transfer(dot)
        @object_memory.transfer(place, value)
      end

      # The CPU is at rest, and the DMA waits for it. The first machine cycle still counts, because the CPU spends it
      # with the opcode after the HALT. Gambatte's ROMs show it (plan 13, decision 3).
      def wait(dots)
        dot = @bus.elapsed_dots
        catch_up(dot)
        dots -= DOTS_PER_BYTE unless @rested_until == dot - dots
        @rested_until = dot
        @start += dots
        @end += dots
        @object_memory.delay_transfer_end(@end)
      end

      private

      def wires_of(address)
        @wires[address >> Bus::BLOCK_ADDRESS_WIDTH] # glossary: block-number
      end

      # The PPU may still need what was there until the end of the machine cycle that copies the first byte. The one
      # after it does not: by then the CPU has used the bus, or been busy or at rest, and any of the three starts the
      # copy. So the picture does not depend on when the PPU draws.
      #
      # Nobody can see a byte before the others, because the CPU and the PPU do not reach OAM until the end, and on the
      # DMG nothing can change the source, because the writes to it are conflicts. So they are all copied now. On the
      # Color, a game may choose another bank meanwhile, and we do not see it (docs/architecture.md, Known gaps).
      def start_copy
        @starting = false
        @start = @next_start
        @end = @start + DOTS
        copy_from(0, @start + DOTS_PER_BYTE)
      end

      # The bytes change after this dot.
      def copy_from(place, dot)
        @object_memory.prepare_transfer(dot)

        while place < SIZE
          @object_memory.transfer(place, @bus.source_byte(@source + place))
          place += 1
        end
      end

      # Which of the 160 bytes is copied in the machine cycle that ends at this dot.
      def place_at(dot) = ((dot - @start) / DOTS_PER_BYTE) - 1
    end
  end
end

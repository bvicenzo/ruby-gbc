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

      SIZE = Ppu::ObjectMemory::SIZE

      # The register has the high byte of the address.
      PAGE_SHIFT = 8
      WORK_RAM_START = 0xC000
      # The number of the block of 8 KiB that starts at $8000.
      VIDEO_BLOCK = 0x8000 >> Bus::BLOCK_ADDRESS_WIDTH

      # `object_memory` gets the bytes. `page` is what the register has when the console starts.
      def initialize(bus:, object_memory:, page:)
        @bus = bus
        @object_memory = object_memory
        @dots_per_byte = bus.dots_per_machine_cycle
        @page = page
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
        # In the machine cycle after the write nothing is copied.
        @next_start = dot + @dots_per_byte
        @starting = true
        @object_memory.start_transfer(@next_start, @next_start + (SIZE * @dots_per_byte))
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

        video?(address) == video?(@source)
      end

      # What the CPU reads in a conflict.
      def read_in_conflict(address, dot) = byte_in_conflict(address, dot)

      # The same, for whoever only looks.
      def byte_in_conflict(_address, dot) = @object_memory.transferred(place_at(dot))

      # What a write of the CPU does in a conflict: its byte goes to OAM. Work RAM is still giving its own at the same
      # time, and only the bits that are on in both stay on. Gambatte's ROMs show it (plan 13, decision 2).
      def write_in_conflict(_address, value, dot)
        value &= @object_memory.transferred(place_at(dot)) if @source >= WORK_RAM_START # glossary: bits-off
        spoil(dot, value)
      end

      # Another bank took the place of the source.
      def source_changed
        dot = @bus.elapsed_dots
        copy_from(place_at(dot) + 1, dot) if dot > @start && dot < @end
      end

      # The CPU is at rest, and the DMA waits for it. The first machine cycle still counts, because the CPU spends it
      # with the opcode after the HALT. Gambatte's ROMs show it (plan 13, decision 3).
      def wait(dots)
        dot = @bus.elapsed_dots
        catch_up(dot)
        dots -= @dots_per_byte unless @rested_until == dot - dots
        @rested_until = dot
        @start += dots
        @end += dots
        @object_memory.delay_transfer_end(@end)
      end

      # It copies a byte in each machine cycle of the CPU, whose speed changed. The bus already has the new one.
      def speed_changed(**)
        dot = @bus.elapsed_dots
        catch_up(dot)
        copied = (dot - @start) / @dots_per_byte
        @dots_per_byte = @bus.dots_per_machine_cycle
        return if dot >= @end

        @start = dot - (copied * @dots_per_byte)
        @end = @start + (SIZE * @dots_per_byte)
        @object_memory.delay_transfer_end(@end)
      end

      private

      def spoil(dot, value)
        @object_memory.prepare_transfer(dot)
        @object_memory.transfer(place_at(dot), value)
      end

      def source_byte(address) = @bus.source_byte(address)

      # Video RAM has wires of its own, and all the others share theirs.
      def video?(address)
        address >> Bus::BLOCK_ADDRESS_WIDTH == VIDEO_BLOCK # glossary: block-number
      end

      # The PPU may still need what was there until the end of the machine cycle that copies the first byte. The one
      # after it does not: by then the CPU has used the bus, or been busy or at rest, and any of the three starts the
      # copy. So the picture does not depend on when the PPU draws.
      #
      # Nobody can see a byte before the others, because the CPU and the PPU do not reach OAM until the end, and on the
      # DMG nothing can change the source, because the writes to it are conflicts. So they are all copied now. On the
      # Color, a game may choose another bank meanwhile, and then `source_changed` copies the rest again.
      def start_copy
        @starting = false
        @start = @next_start
        @end = @start + (SIZE * @dots_per_byte)
        copy_from(0, @start + @dots_per_byte)
      end

      # The bytes change after this dot.
      def copy_from(place, dot)
        @object_memory.prepare_transfer(dot)

        while place < SIZE
          @object_memory.transfer(place, source_byte(@source + place))
          place += 1
        end
      end

      # Which of the 160 bytes is copied in the machine cycle that ends at this dot.
      def place_at(dot) = ((dot - @start) / @dots_per_byte) - 1
    end
  end
end

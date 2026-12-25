# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      # The DMA of the Color: a circuit that copies to video RAM with no help from the CPU, which waits meanwhile
      # (https://gbdev.io/pandocs/VDMA.html). A program chooses the addresses, and then writes to `VDMA_LEN`, also called
      # HDMA5, how much to copy and in which of two ways:
      #
      # - GDMA, for general purpose: all the blocks at once.
      # - HDMA, for HBlank: one block at the end of each line, while the game goes on.
      #
      # This object decides when a block is copied, and asks for it. The console sees that at the deadlines, and has the
      # CPU make way, which calls `run`. What Pan Docs does not say is in plans/29-vram-dma.md, decisions 4 and 5.
      class VideoDma
        LENGTH = 0xFF55
        ADDRESSES = [*BlockCopier::ADDRESSES, LENGTH].freeze

        # On when no HDMA runs, for who reads. For who writes, on when it is an HDMA that starts.
        HBLANK_BIT = Bits::BIT_7
        # How many blocks are left, minus 1. When the last one is copied it goes from 0 to 127, and so the register
        # reads $FF.
        LENGTH_MASK = 0b0111_1111

        # What a register that is only for writing reads.
        WRITE_ONLY = 0xFF

        # For the DMA an HBlank starts, and ends, this long after the interrupt of mode 0 would. It is the number with
        # which Gambatte's `dma/hdma_*` pass, whose own is in `isHdmaPeriod`
        # (https://github.com/pokemon-speedrunning/gambatte-core/blob/master/libgambatte/src/video.cpp,
        # plans/29-vram-dma.md, decision 4).
        DOTS_AFTER_HBLANK_REQUEST = 1

        # The deadline of a block that is asked for already.
        NOW = 0

        # When the next block may have to be copied, in dots of the clock.
        attr_reader :deadline

        # `copier` has the addresses, and copies a block when it is told to.
        def initialize(bus:, interrupts:, timing:, copier:)
          @bus = bus
          @interrupts = interrupts
          @timing = timing
          @copier = copier
          @length = LENGTH_MASK
          @hblank_copy = false
          @blocks_requested = 0
          @resting = false
          @waiting = false
          @rested_in_hblank = false
          @deadline = NEVER
          interrupts.attach(self)
        end

        def read(address)
          return WRITE_ONLY unless address == LENGTH

          @hblank_copy ? @length : HBLANK_BIT | @length # glossary: bits-on
        end

        def write(address, value)
          address == LENGTH ? start_or_stop(value) : @copier.write(address, value)
        end

        def catch_up(dot = @bus.elapsed_dots)
          while dot >= @deadline && @blocks_requested.zero?
            @blocks_requested = 1 if hblank?(@deadline)
            find_deadline(@deadline)
          end
        end

        # Whether the CPU has to make way for a copy.
        def requested? = @blocks_requested != 0

        # Copies what was asked for, and the clock goes on. An HBlank that starts meanwhile is lost.
        def run
          blocks = @blocks_requested
          @blocks_requested = 0
          blocks.times do
            @copier.copy_block
            @length = (@length - 1) & LENGTH_MASK # glossary: low-bits
            next if @length != LENGTH_MASK && !@copier.past_the_end?

            @hblank_copy = false
            break
          end
          next_look = @bus.next_access_dot
          find_deadline(next_look)
          @interrupts.catch_up_devices(next_look)
        end

        # A CPU at rest gets no copies. If one was about to start, it waits until the CPU wakes up.
        def cpu_rests(dot)
          catch_up(dot)
          @waiting = requested?
          @rested_in_hblank = hblank?(dot)
          @blocks_requested = 0
          @resting = true
          find_deadline(dot)
        end

        # Whether a block waits for the CPU to wake up.
        def waiting? = @waiting

        # A block is copied now if it waited, or if the CPU went to rest outside an HBlank and wakes up inside one.
        def cpu_wakes(dot)
          @resting = false
          @blocks_requested = 1 if @waiting || (@hblank_copy && !@rested_in_hblank && hblank?(dot))
          @waiting = false
          find_deadline(dot)
        end

        # The speed changed, in the pause of `STOP`. A block that waits is copied in it if the speed is now the double,
        # and that ends the HDMA. The block is not even counted. Gambatte does this too
        # (https://github.com/pokemon-speedrunning/gambatte-core/blob/master/libgambatte/src/memory.cpp, `Memory::stop`).
        def speed_changed(double:)
          return unless @waiting && double

          @waiting = false
          @hblank_copy = false
          @copier.copy_block_at_once
        end

        # With the LCD off there are no lines, and an HDMA copies one block and no more.
        def lcd_stopped
          @blocks_requested = 1 if @hblank_copy
          find_deadline(@bus.elapsed_dots)
        end

        def lcd_started(dot) = find_deadline(dot)

        private

        # A block whose HBlank has come already is still copied, even if the program gives the others up now.
        def start_or_stop(value)
          catch_up
          @length = value & LENGTH_MASK # glossary: low-bits
          if value.nobits?(HBLANK_BIT)
            @blocks_requested = @length + 1 unless @hblank_copy
            @hblank_copy = false
          elsif !@hblank_copy
            start_hblank_copy
          end
          find_deadline(@bus.elapsed_dots)
        end

        # The first block does not wait for an HBlank that is there already when the CPU makes way.
        def start_hblank_copy
          @hblank_copy = true
          @blocks_requested = 1 if !@timing.running? || hblank?(@bus.next_access_dot)
        end

        def find_deadline(dot)
          @deadline = requested? ? NOW : next_hblank(dot)
          @interrupts.deadline_changed
        end

        def next_hblank(dot)
          return NEVER unless @hblank_copy && !@resting && @timing.running?

          @timing.next_hblank_request(dot - DOTS_AFTER_HBLANK_REQUEST) + DOTS_AFTER_HBLANK_REQUEST
        end

        def hblank?(dot)
          return false unless @timing.running?

          dot -= DOTS_AFTER_HBLANK_REQUEST
          line, dot_in_line = @timing.position(dot).divmod(FrameTiming::DOTS_PER_LINE)

          line < FrameTiming::VISIBLE_LINES && @timing.hblank_requested?(dot, dot_in_line)
        end
      end
    end
  end
end

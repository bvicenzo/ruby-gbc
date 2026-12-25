# frozen_string_literal: true

module Ruby
  module Gbc
    module Cgb
      module Sound
        # The fourth channel of the Color. A counter of its own says when the shift register takes a step. SameBoy also
        # has what a change of the period leaves in the shift register at some moments
        # (https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, GB_IO_NR43). It says that this is not always the
        # same, even in one console, so we do not have it.
        class Noise < Apu::Noise
          include LostLength

          # Where a note that starts late leaves the shift register, which the others leave at 0.
          REGISTER_AFTER_LATE_START = 0b0101_0101

          def write(register, value, dot)
            @counter.run(dot)
            super
            @next_step_dot = @counter.next_step_dot
          end

          private

          def reset
            super
            @counter = NoiseCounter.new(sequencer: @sequencer)
          end

          def new_envelope = Envelope.new

          def write_period(value, dot)
            super
            shift = Bits.bit_field(value, position: PERIOD_SHIFT, width: 4)

            @counter.change_period(divider: Bits.keep_bits(value, DIVIDER_MASK), shift:, dot:) { take_step(dot) }
          end

          def take_step(dot)
            was_high = @high
            shift_register
            play(dot) if @on && @high != was_high
          end

          def disconnect(dot)
            @counter.stop(dot) if @on
            super
          end

          def trigger(dot)
            @shift_register = @on && @counter.late?(dot) ? REGISTER_AFTER_LATE_START : 0
            @counter.start(dot, playing: @on, converter_on: @envelope.converter_on?) { take_step(dot) }
            super
          end

          def start_note(_dot)
            @high = false
          end
        end
      end
    end
  end
end

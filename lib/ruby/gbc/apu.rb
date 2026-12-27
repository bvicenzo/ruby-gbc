# frozen_string_literal: true

require_relative 'apu/length_counter'
require_relative 'apu/envelope'
require_relative 'apu/sweep'
require_relative 'apu/sequencer'
require_relative 'apu/sample_buffer'
require_relative 'apu/high_pass_filter'
require_relative 'apu/mixer'
require_relative 'apu/output'
require_relative 'apu/channel'
require_relative 'apu/channel_with_envelope'
require_relative 'apu/pitch'
require_relative 'apu/pulse'
require_relative 'apu/swept_pulse'
require_relative 'apu/wave'
require_relative 'apu/noise'

module Ruby
  module Gbc
    # The sound (https://gbdev.io/pandocs/Audio.html). It has four channels: two pulses, a wave and a noise. It
    # interrupts nobody, so nothing makes it keep up with the CPU: it runs when a program touches its registers or DIV,
    # and at the end of a frame.
    class Apu
      FIRST_REGISTER = 0xFF10
      VOLUME = 0xFF24
      PANNING = 0xFF25
      MASTER = 0xFF26
      ADDRESSES = (FIRST_REGISTER..MASTER)
      WAVE_RAM_ADDRESSES = (0xFF30..0xFF3F)

      # Those of the first channel after its sweep.
      FIRST_LENGTH = 0xFF11
      FIRST_ENVELOPE = 0xFF12
      FIRST_PERIOD_LOW = 0xFF13
      FIRST_CONTROL = 0xFF14

      POWER = Bits::BIT_7
      # Each channel has 5 registers, one channel after the other, and the second of each is the length
      # (https://gbdev.io/pandocs/Audio_Registers.html).
      REGISTERS_PER_CHANNEL = 5
      CHANNEL_REGISTERS = (FIRST_REGISTER...VOLUME)

      # The bits that read 1, whatever was written
      # (https://gbdev.gg8.se/wiki/articles/Gameboy_sound_hardware#Register_Reading).
      UNREADABLE_BITS = [
        [0x80, 0x3F, 0x00, 0xFF, 0xBF],
        [0xFF, 0x3F, 0x00, 0xFF, 0xBF],
        [0x7F, 0xFF, 0x9F, 0xFF, 0xBF],
        [0xFF, 0xFF, 0x00, 0x00, 0xBF],
        [0x00, 0x00, 0x70]
      ].flatten.freeze

      # Those of the DMG.
      CHANNELS = [SweptPulse, Pulse, Wave, Noise].freeze

      # Enough for the envelope of any note to end.
      TICKS_OF_LONGEST_ENVELOPE = Envelope::VOLUMES * Envelope::TICKS_WITHOUT_PACE

      # What half of the buffer holds, so that the samples of a run always fit. The sequencer cuts a run much sooner,
      # unless a console in STOP holds its counter.
      LONGEST_RUN_IN_DOTS = SampleBuffer::CAPACITY / 2 * SampleBuffer::DOTS_PER_SECOND / SampleBuffer::RATE

      # The samples of the last frame that ended: 16-bit numbers, the left and the right of each sample in turns.
      attr_reader :samples

      # `clock` answers `elapsed_dots`. `registers` has what to write to them first, in order. `channels` has the class of
      # each of the four.
      def initialize(clock:, system_counter:, registers:, channels: CHANNELS)
        @clock = clock
        @sequencer = Sequencer.new(system_counter:)
        @output = Output.new
        @mixer = @output.mixer
        connect_channels(channels)
        @registers = Array.new(ADDRESSES.size, 0)
        @on = false
        @samples = []
        @played_until = clock.elapsed_dots
        @next_edge_dot = @sequencer.next_edge_dot(@played_until)
        registers.each { |address, value| write(address, value) }
      end

      # Goes to a moment long after the last write, when every note has faded: to a step of the sequencer that is about
      # to come, and to a step of the wave of the first channel, with the dots that are left of it.
      def go_on_from(sequencer_step:, wave_step:, dots_to_wave_step:)
        TICKS_OF_LONGEST_ENVELOPE.times { run_envelopes }
        @output.rest
        @sequencer.skip_to(sequencer_step)
        @swept_pulse.go_on_from(wave_step:, next_step_dot: @played_until + dots_to_wave_step)
      end

      def read(address)
        catch_up
        return @wave.read_ram(address - WAVE_RAM_ADDRESSES.begin, @played_until) if address > MASTER

        position = address - FIRST_REGISTER
        value = address == MASTER ? status : @registers[position]

        value | UNREADABLE_BITS[position] # glossary: bits-on
      end

      # With the power off, only the power itself can be written, the lengths and the wave
      # (https://gbdev.io/pandocs/Audio_Registers.html, the note about the power).
      def write(address, value)
        catch_up
        return @wave.write_ram(address - WAVE_RAM_ADDRESSES.begin, value, @played_until) if address > MASTER
        return switch_power(on: value.anybits?(POWER)) if address == MASTER
        return write_length(address, value) unless @on

        @registers[address - FIRST_REGISTER] = value
        case address
        when VOLUME then @mixer.amplify(value, @played_until)
        when PANNING then @mixer.pan(value, @played_until)
        else write_channel(address, value)
        end
      end

      # Runs until now, from one half of a step of the sequencer to the next.
      def catch_up
        dot = @clock.elapsed_dots
        while @next_edge_dot <= dot
          run_channels(@next_edge_dot)
          @sequencer.in_second_half?(@played_until) ? prepare_envelopes : take_step
          @next_edge_dot = @sequencer.next_edge_dot(@played_until)
        end
        run_channels(dot)
      end

      # A program took the system counter back to 0, from the value given. If the bit that the sequencer watches was on,
      # it went off (https://gbdev.io/pandocs/Audio_details.html#div-apu).
      def counter_reset(last_value)
        take_step if @sequencer.watched_bit_on?(last_value)
        @next_edge_dot = @sequencer.next_edge_dot(@played_until)
      end

      # The counter went back to 0 too, and since the change it has the speed of the CPU. Some dots have passed.
      def speed_changed(last_value, double:)
        take_step if @sequencer.watched_bit_on?(last_value)
        @sequencer.speed_changed(double:)
        run_channels(@clock.elapsed_dots)
        @next_edge_dot = @sequencer.next_edge_dot(@played_until)
      end

      # What a channel, from 0 to 3, gives to its converter now
      # (https://gbdev.io/pandocs/Audio_details.html#audio-digital-outputs-cgb-only).
      def level_of(channel)
        catch_up
        @mixer.number_of(channel)
      end

      # The frame ended, and its samples are ready.
      def finish_frame
        catch_up
        @samples = @output.finish(@played_until)
      end

      private

      # In the order of their registers, of their places in the mixer and of their bits in the register of the power.
      def connect_channels(channels)
        @channels = channels
          .each_with_index
          .map { |channel, number| channel.new(number, mixer: @mixer, sequencer: @sequencer) }
          .freeze
        @swept_pulse, pulse, @wave, noise = @channels
        @channels_with_envelope = [@swept_pulse, pulse, noise].freeze
      end

      # Whether each channel plays, in the lowest bits.
      def status
        power = @on ? POWER : 0

        power + @channels.each_with_index.sum { |channel, number| channel.on? ? 1 << number : 0 }
      end

      def run_channels(dot)
        while @played_until < dot
          stop = [dot, @played_until + LONGEST_RUN_IN_DOTS].min
          @output.make_room(@played_until, stop)
          @channels.each { |channel| channel.run(stop) }
          @played_until = stop
        end
      end

      def take_step
        step = @sequencer.advance
        return unless @on

        @channels.each { |channel| channel.tick_length(@played_until) } if Sequencer.length_step?(step)
        @swept_pulse.tick_sweep(@played_until) if Sequencer.sweep_step?(step)
        count_envelopes if Sequencer.envelope_step?(step)
        move_envelopes
      end

      def run_envelopes
        count_envelopes
        prepare_envelopes
        move_envelopes
      end

      def count_envelopes
        @channels_with_envelope.each(&:count_envelope)
      end

      def prepare_envelopes
        @channels_with_envelope.each(&:prepare_envelope)
      end

      def move_envelopes
        @channels_with_envelope.each { |channel| channel.move_envelope(@played_until) }
      end

      def switch_power(on:)
        return if on == @on

        @on = on
        on ? @sequencer.restart(@played_until) : clear
      end

      def clear
        @registers.fill(0)
        @mixer.pan(0, @played_until)
        @mixer.amplify(0, @played_until)
        @channels.each { |channel| channel.turn_off_power(@played_until) }
        @output.follow_converters(@played_until)
      end

      def write_channel(address, value)
        number, register = (address - FIRST_REGISTER).divmod(REGISTERS_PER_CHANNEL)

        @channels[number].write(register, value, @played_until)
        @output.follow_converters(@played_until)
      end

      def write_length(address, value)
        return unless CHANNEL_REGISTERS.cover?(address)

        number, register = (address - FIRST_REGISTER).divmod(REGISTERS_PER_CHANNEL)
        @channels[number].load_length(value) if register == Channel::LENGTH
      end
    end
  end
end

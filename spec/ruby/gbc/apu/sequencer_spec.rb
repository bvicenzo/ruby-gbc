# frozen_string_literal: true

# The facts are in https://gbdev.io/pandocs/Audio_details.html#div-apu. The order of the steps is that of
# https://gbdev.gg8.se/wiki/articles/Gameboy_sound_hardware#Frame_Sequencer, and Blargg's `07-len sweep period sync`
# judges where it starts.
RSpec.describe Ruby::Gbc::Apu::Sequencer do
  describe '#next_step_dot' do
    subject(:sequencer) { described_class.new(system_counter:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock:, start: 100) }

    context 'when the bit 4 of DIV goes off later' do
      it('is when it does, 8192 dots after the counter was 0') { expect(sequencer.next_step_dot(0)).to eq(8092) }
    end

    context 'when the bit 4 of DIV goes off now' do
      it('is the next time') { expect(sequencer.next_step_dot(8092)).to eq(16_284) }
    end

    context 'when the counter is held at 0' do
      before { system_counter.hold }

      it('never comes') { expect(sequencer.next_step_dot(0)).to eq(Ruby::Gbc::NEVER) }
    end
  end

  # https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, GB_apu_div_event and GB_apu_div_secondary_event
  describe '#next_edge_dot' do
    subject(:sequencer) { described_class.new(system_counter:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock:, start: 100) }

    context 'when the bit 4 of DIV is off' do
      it('is when it goes on') { expect(sequencer.next_edge_dot(0)).to eq(3996) }
    end

    context 'when the bit 4 of DIV goes on now' do
      it('is when it goes off') { expect(sequencer.next_edge_dot(3996)).to eq(8092) }
    end

    context 'when the counter is held at 0' do
      before { system_counter.hold }

      it('never comes') { expect(sequencer.next_edge_dot(0)).to eq(Ruby::Gbc::NEVER) }
    end
  end

  describe '#in_second_half?' do
    subject(:sequencer) { described_class.new(system_counter:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock:, start: 100) }

    it 'is when the bit 4 of DIV is on', :aggregate_failures do
      expect(sequencer).not_to be_in_second_half(3995)
      expect(sequencer).to be_in_second_half(3996)
      expect(sequencer).not_to be_in_second_half(8092)
    end
  end

  # https://gbdev.io/pandocs/Audio_details.html#div-apu: at double speed it is the bit 5 of DIV, so the rate is the same.
  describe '#speed_changed' do
    subject(:sequencer) { described_class.new(system_counter:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock:) }

    context 'when the speed is the double' do
      before do
        system_counter.change_speed(double: true) { clock }
        sequencer.speed_changed(double: true)
      end

      it('still takes a step in 8192 dots') { expect(sequencer.next_step_dot(0)).to eq(8192) }

      it 'watches the bit 5 of DIV', :aggregate_failures do
        expect(sequencer).not_to be_watched_bit_on(0x1FFF)
        expect(sequencer).to be_watched_bit_on(0x2000)
      end

      # A machine cycle has 2 dots.
      it 'hears a note 2 dots later', :aggregate_failures do
        sequencer.skip_to(6)

        expect(sequencer).not_to be_before_envelope_tick(8189)
        expect(sequencer).to be_before_envelope_tick(8190)
      end
    end

    context 'when the speed is the normal one again' do
      before { [true, false].each { |double| sequencer.speed_changed(double:) } }

      it('watches the bit 4 of DIV') { expect(sequencer).to be_watched_bit_on(0x1000) }
    end
  end

  describe '#advance' do
    subject(:sequencer) { described_class.new(system_counter:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }

    context 'when the bit 4 of DIV was off 4 dots after the start' do
      let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock:, start: 0x0FFB) }

      before { sequencer.restart(0) }

      it('goes through the 8 steps, and starts again') do
        expect(Array.new(9) { sequencer.advance }).to eq([0, 1, 2, 3, 4, 5, 6, 7, 0])
      end
    end

    # https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, skip_div_event. The start is only heard 4 dots later, as
    # Gambatte's `ch2_late_reset_nr52_2b` shows.
    context 'when the bit 4 of DIV was on 4 dots after the start' do
      let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock:, start: 0x0FFC) }

      before { sequencer.restart(0) }

      it('has one step more before the first, in which nothing happens') do
        expect(Array.new(3) { sequencer.advance }).to eq([described_class::EMPTY_STEP, 0, 1])
      end
    end

    # The step that comes in those 4 dots does not count for a sound that was not heard yet.
    context 'when the bit 4 of DIV goes off within 4 dots of the start' do
      let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock:, start: 0x1FFC) }

      before { sequencer.restart(0) }

      it('has one step more before the first, in which nothing happens') do
        expect(Array.new(3) { sequencer.advance }).to eq([described_class::EMPTY_STEP, 0, 1])
      end
    end
  end

  # https://github.com/LIJI32/SameBoy/blob/master/Core/apu.c, lf_div
  describe '#dots_to_alignment' do
    subject(:sequencer) { described_class.new(system_counter:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock:) }

    before { sequencer.restart(102) }

    it 'counts blocks of 4 dots from when the sound was turned on', :aggregate_failures do
      expect(sequencer.dots_to_alignment(202)).to eq(0)
      expect(sequencer.dots_to_alignment(203)).to eq(3)
      expect(sequencer.dots_to_alignment(204)).to eq(2)
    end
  end

  describe '#dots_on' do
    subject(:sequencer) { described_class.new(system_counter:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock:) }

    before { sequencer.restart(102) }

    it('is how long ago the sound was turned on') { expect(sequencer.dots_on(202)).to eq(100) }
  end

  describe '#between_length_ticks?' do
    subject(:sequencer) { described_class.new(system_counter:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock:, start: 0x1000) }

    context 'when the next step is the empty one' do
      before { sequencer.restart(0) }

      it { expect(sequencer).to be_between_length_ticks }
    end

    context 'when the next step is even' do
      before do
        sequencer.restart(0)
        sequencer.advance
      end

      it { expect(sequencer).not_to be_between_length_ticks }
    end

    context 'when the next step is odd' do
      before do
        sequencer.restart(0)
        2.times { sequencer.advance }
      end

      it { expect(sequencer).to be_between_length_ticks }
    end
  end

  describe '#before_envelope_tick?' do
    subject(:sequencer) { described_class.new(system_counter:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock:) }

    context 'when the next step is the last but one' do
      before { sequencer.skip_to(6) }

      # Gambatte's `ch2_init_reset_env_counter_timing_10` and `_11`, on each side of the difference.
      context 'and it comes in more than 4 dots' do
        it { expect(sequencer).not_to be_before_envelope_tick(8187) }
      end

      context 'and it comes in 4 dots' do
        it { expect(sequencer).to be_before_envelope_tick(8188) }
      end
    end

    # The ticks were counted at the step before this one.
    context 'when the next step is the last' do
      before { sequencer.skip_to(7) }

      it { expect(sequencer).not_to be_before_envelope_tick(8188) }
    end
  end

  # Gambatte's `ch1_init_reset_sweep_counter_timing_3` and `_4` judge it.
  describe '#before_sweep_tick?' do
    subject(:sequencer) { described_class.new(system_counter:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock:) }

    context 'when the next step does not move the pitch' do
      before { sequencer.skip_to(1) }

      it { expect(sequencer).not_to be_before_sweep_tick(8188) }
    end

    context 'when the next step moves the pitch' do
      before { sequencer.skip_to(2) }

      context 'and it comes in more than 4 dots' do
        it { expect(sequencer).not_to be_before_sweep_tick(8187) }
      end

      context 'and it comes in 4 dots' do
        it { expect(sequencer).to be_before_sweep_tick(8188) }
      end
    end
  end
end

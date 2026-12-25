# frozen_string_literal: true

# What the registers read is in https://gbdev.gg8.se/wiki/articles/Gameboy_sound_hardware#Register_Reading, and Blargg's
# `01-registers` judges it.
RSpec.describe Ruby::Gbc::Apu do
  describe '#read' do
    subject(:apu) { described_class.new(clock:, system_counter:, registers: { described_class::MASTER => 0x80 }) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock:) }

    context 'when everything is 0' do
      it 'has 1 in the bits that cannot be read, for the first channel' do
        expect((0xFF10..0xFF14).map { |address| apu.read(address) }).to eq([0x80, 0x3F, 0x00, 0xFF, 0xBF])
      end

      it 'has 1 in the bits that cannot be read, for the second' do
        expect((0xFF15..0xFF19).map { |address| apu.read(address) }).to eq([0xFF, 0x3F, 0x00, 0xFF, 0xBF])
      end

      it 'has 1 in the bits that cannot be read, for the third' do
        expect((0xFF1A..0xFF1E).map { |address| apu.read(address) }).to eq([0x7F, 0xFF, 0x9F, 0xFF, 0xBF])
      end

      it 'has 1 in the bits that cannot be read, for the fourth' do
        expect((0xFF1F..0xFF23).map { |address| apu.read(address) }).to eq([0xFF, 0xFF, 0x00, 0x00, 0xBF])
      end

      it 'reads all of the volume and the panning, and which channels are on' do
        expect((0xFF24..0xFF26).map { |address| apu.read(address) }).to eq([0x00, 0x00, 0xF0])
      end
    end

    context 'when a register was written' do
      before { apu.write(0xFF11, 0b1000_0101) }

      it('gives the bits that can be read') { expect(apu.read(0xFF11)).to eq(0b1011_1111) }
    end

    context 'when a channel plays' do
      context 'and it is the second' do
        before { { 0xFF17 => 0xF0, 0xFF19 => 0x80 }.each { |address, value| apu.write(address, value) } }

        it('says so in $FF26') { expect(apu.read(0xFF26)).to eq(0b1111_0010) }
      end

      context 'and it is the third' do
        before { { 0xFF1A => 0x80, 0xFF1E => 0x80 }.each { |address, value| apu.write(address, value) } }

        it('says so in $FF26') { expect(apu.read(0xFF26)).to eq(0b1111_0100) }
      end

      context 'and it is the fourth' do
        before { { 0xFF21 => 0xF0, 0xFF23 => 0x80 }.each { |address, value| apu.write(address, value) } }

        it('says so in $FF26') { expect(apu.read(0xFF26)).to eq(0b1111_1000) }
      end
    end
  end

  describe '#write' do
    subject(:apu) { described_class.new(clock:, system_counter:, registers:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock:) }

    context 'when the power is off' do
      let(:registers) { {} }

      it 'ignores it', :aggregate_failures do
        expect { apu.write(0xFF12, 0xF0) }.not_to change { apu.read(0xFF12) }.from(0x00)
        expect { apu.write(0xFF24, 0x77) }.not_to change { apu.read(0xFF24) }.from(0x00)
        expect { apu.write(0xFF25, 0xF3) }.not_to change { apu.read(0xFF25) }.from(0x00)
      end

      # The DMG only: the note about the power in https://gbdev.io/pandocs/Audio_Registers.html
      it 'takes the length of a channel all the same, but not what shares the register', :aggregate_failures do
        apu.write(0xFF16, 0b1011_1111)
        apu.write(0xFF26, 0x80)
        apu.write(0xFF17, 0xF0)
        apu.write(0xFF19, 0xC0)
        allow(clock).to receive(:elapsed_dots).and_return(8192)

        expect(apu.read(0xFF26)).to eq(0xF0)
        expect(apu.read(0xFF16)).to eq(0x3F)
      end
    end

    context 'when it turns the power off' do
      let(:registers) { { 0xFF26 => 0x80, 0xFF24 => 0x77, 0xFF25 => 0xFF, 0xFF17 => 0xF0, 0xFF19 => 0x80 } }

      before { apu.write(0xFF26, 0x00) }

      it 'takes every register to 0, and ends the notes', :aggregate_failures do
        expect([0xFF24, 0xFF25, 0xFF17].map { |address| apu.read(address) }).to eq([0, 0, 0])
        expect(apu.read(0xFF26)).to eq(0x70)
      end
    end

    context 'when it turns on the power that was on' do
      let(:registers) { { 0xFF26 => 0x80, 0xFF24 => 0x77 } }

      it('changes nothing') { expect { apu.write(0xFF26, 0x80) }.not_to change { apu.read(0xFF24) }.from(0x77) }
    end

    context 'when it goes to the wave of the third channel' do
      let(:registers) { {} }

      it 'takes it even with the power off, and reads it all', :aggregate_failures do
        apu.write(0xFF30, 0x12)
        apu.write(0xFF3F, 0x34)

        expect([0xFF30, 0xFF31, 0xFF3F].map { |address| apu.read(address) }).to eq([0x12, 0x00, 0x34])
      end
    end

    context 'when it goes to the register of what plays' do
      let(:registers) { { 0xFF26 => 0x80 } }

      it 'does not start a channel' do
        expect { apu.write(0xFF26, 0x8F) }.not_to change { apu.read(0xFF26) }.from(0xF0)
      end
    end
  end

  # With a period of $7FF, a step of the wave has 4 dots, and the first has 8 more. With the duty of 50%, the wave is high
  # from the step 5 on, 12 + 4 * 4 dots after the note starts.
  describe '#level_of' do
    subject(:apu) { described_class.new(clock:, system_counter:, registers:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock:) }
    let(:registers) { { 0xFF26 => 0x80, 0xFF16 => 0x80, 0xFF17 => 0xA0, 0xFF18 => 0xFF, 0xFF19 => 0x87 } }

    before { apu.catch_up }

    it 'is what the channel plays now, even when it goes to no side', :aggregate_failures do
      allow(clock).to receive(:elapsed_dots).and_return(27)
      expect(apu.level_of(1)).to eq(0)
      allow(clock).to receive(:elapsed_dots).and_return(28)
      expect(apu.level_of(1)).to eq(0xA)
    end
  end

  describe '#samples' do
    subject(:apu) { described_class.new(clock:, system_counter:, registers:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock:) }

    context 'when no frame ended' do
      let(:registers) { {} }

      it { expect(apu.samples).to be_empty }
    end

    # https://gbdev.io/pandocs/Audio_details.html#obscure-behavior: the output is 0 at once, and the filter waits.
    context 'when every converter loses its power in the middle of a frame' do
      let(:registers) { { 0xFF26 => 0x80, 0xFF25 => 0xFF, 0xFF24 => 0x77, 0xFF17 => 0x08 } }

      it 'is silent, and goes on from where it was when one has power again', :aggregate_failures do
        apu.catch_up
        allow(clock).to receive(:elapsed_dots).and_return(20_000)
        apu.write(0xFF17, 0x00)
        allow(clock).to receive(:elapsed_dots).and_return(60_000)
        apu.finish_frame
        level_before = apu.samples[2 * 227]
        expect(level_before).to be > 100
        expect(apu.samples.last(2 * 450).uniq).to eq([0])

        apu.write(0xFF17, 0x08)
        allow(clock).to receive(:elapsed_dots).and_return(70_000)
        apu.finish_frame
        expect(apu.samples[2]).to be_within(5).percent_of(level_before)
      end
    end

    context 'when a frame ended' do
      let(:registers) { { 0xFF26 => 0x80, 0xFF25 => 0xFF, 0xFF24 => 0x77, 0xFF17 => 0xF0, 0xFF19 => 0x87 } }

      before do
        apu.catch_up
        allow(clock).to receive(:elapsed_dots).and_return(70_224)
        apu.finish_frame
      end

      it('has its sound') { expect(apu.samples.uniq.size).to be > 1 }
    end
  end

  describe '#go_on_from' do
    subject(:apu) { described_class.new(clock:, system_counter:, registers:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock:) }
    # The shortest note, that also fades.
    let(:registers) do
      { 0xFF26 => 0x80, 0xFF25 => 0xFF, 0xFF24 => 0x77, 0xFF11 => 0x3F, 0xFF12 => 0xF7, 0xFF14 => 0xC7 }
    end

    before { apu.go_on_from(sequencer_step: 1, wave_step: 2, dots_to_wave_step: 28) }

    it 'has every note already faded, and yet on', :aggregate_failures do
      allow(clock).to receive(:elapsed_dots).and_return(8000)
      apu.finish_frame

      expect(apu.samples.uniq.size).to eq(1)
      expect(apu.read(0xFF26)).to eq(0xF1)
    end

    # The step 1 does nothing, and the step 2 ends the length.
    it 'takes the steps of the sequencer from the one given', :aggregate_failures do
      allow(clock).to receive(:elapsed_dots).and_return(8192)
      expect(apu.read(0xFF26)).to eq(0xF1)
      allow(clock).to receive(:elapsed_dots).and_return(2 * 8192)
      expect(apu.read(0xFF26)).to eq(0xF0)
    end
  end

  describe '#catch_up' do
    subject(:apu) { described_class.new(clock:, system_counter:, registers:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock:) }

    # Such as when a test takes the console step by step, and listens to nothing. The filter takes the
    # levels of this note, which are half of the time at each side, less than 15% away.
    context 'when nobody took the samples of a long time' do
      let(:registers) { { 0xFF26 => 0x80, 0xFF25 => 0xFF, 0xFF16 => 0x80, 0xFF17 => 0xF0, 0xFF19 => 0x87 } }
      let(:highest) { 15 * described_class::Mixer::LOUDNESS }

      it 'still has the right levels in those that come next' do
        apu.catch_up
        allow(clock).to receive(:elapsed_dots).and_return(250_000)
        apu.finish_frame

        expect(apu.samples.minmax)
          .to match([be_within(15).percent_of(-highest), be_within(15).percent_of(highest)])
      end

      # A console in STOP holds the counter, and with it the sequencer.
      it 'does so also when the sequencer takes no steps' do
        system_counter.hold
        apu.counter_reset(0)
        allow(clock).to receive(:elapsed_dots).and_return(1_000_000)
        apu.finish_frame

        expect(apu.samples.minmax)
          .to match([be_within(15).percent_of(-highest), be_within(15).percent_of(highest)])
      end
    end

    # The tick of the envelopes is in the last of the 8 steps.
    context 'when the volume of a note goes down' do
      let(:registers) { { 0xFF26 => 0x80, 0xFF25 => 0xFF } }

      before do
        apu.write(0xFF16, 0xC0)
        apu.write(0xFF17, 0x11)
        apu.write(0xFF18, 0xFF)
        apu.write(0xFF19, 0x87)
      end

      it 'is silent after 8 steps of the sequencer', :aggregate_failures do
        allow(clock).to receive(:elapsed_dots).and_return(8 * 8192)
        apu.finish_frame
        expect(apu.samples.last(200).uniq.size).to be > 1
        allow(clock).to receive(:elapsed_dots).and_return((8 * 8192) + 150_000)
        apu.finish_frame
        expect(apu.samples.last(200).uniq).to eq([0])
      end
    end

    # Twice $400 is too high, and the first tick of the sweep is in the third step. It is seen 2 dots later.
    context 'when the first channel slides up' do
      let(:registers) { { 0xFF26 => 0x80, 0xFF10 => 0x10, 0xFF12 => 0xF0, 0xFF14 => 0x84 } }

      before { apu.catch_up }

      it 'ends the note in the third step', :aggregate_failures do
        allow(clock).to receive(:elapsed_dots).and_return((3 * 8192) + 1)
        expect(apu.read(0xFF26)).to eq(0xF1)
        allow(clock).to receive(:elapsed_dots).and_return((3 * 8192) + 2)
        expect(apu.read(0xFF26)).to eq(0xF0)
      end
    end
  end

  describe '#counter_reset' do
    subject(:apu) { described_class.new(clock:, system_counter:, registers:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock:) }
    # The shortest note, in the second channel.
    let(:registers) { { 0xFF26 => 0x80, 0xFF16 => 0x3F, 0xFF17 => 0xF0, 0xFF19 => 0xC0 } }

    before { system_counter.attach(apu) }

    # https://gbdev.io/pandocs/Audio_details.html#div-apu
    context 'when the bit 4 of DIV was on' do
      before do
        allow(clock).to receive(:elapsed_dots).and_return(4096)
        system_counter.write(0xFF04, 0)
      end

      it('takes a step at once') { expect(apu.read(0xFF26)).to eq(0xF0) }
    end

    context 'when the bit 4 of DIV was off' do
      before do
        allow(clock).to receive(:elapsed_dots).and_return(4095)
        system_counter.write(0xFF04, 0)
      end

      it 'waits for a whole period from there', :aggregate_failures do
        allow(clock).to receive(:elapsed_dots).and_return(4095 + 8191)
        expect(apu.read(0xFF26)).to eq(0xF2)
        allow(clock).to receive(:elapsed_dots).and_return(4095 + 8192)
        expect(apu.read(0xFF26)).to eq(0xF0)
      end
    end
  end

  # Gambatte's `speedchange_ch2_nr52_*` judge it.
  describe '#speed_changed' do
    subject(:apu) { described_class.new(clock:, system_counter:, registers:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock:) }
    # The shortest note, in the second channel.
    let(:registers) { { 0xFF26 => 0x80, 0xFF16 => 0x3F, 0xFF17 => 0xF0, 0xFF19 => 0xC0 } }

    before { system_counter.attach(apu) }

    context 'when the bit 4 of DIV was on' do
      before do
        allow(clock).to receive(:elapsed_dots).and_return(4096)
        system_counter.change_speed(double: true) { allow(clock).to receive(:elapsed_dots).and_return(4100) }
      end

      it('takes a step at once') { expect(apu.read(0xFF26)).to eq(0xF0) }
    end

    context 'when the bit 4 of DIV was off' do
      before do
        allow(clock).to receive(:elapsed_dots).and_return(4000)
        system_counter.change_speed(double: true) { allow(clock).to receive(:elapsed_dots).and_return(4004) }
      end

      it 'waits for a whole period from after the change', :aggregate_failures do
        allow(clock).to receive(:elapsed_dots).and_return(4004 + 8191)
        expect(apu.read(0xFF26)).to eq(0xF2)
        allow(clock).to receive(:elapsed_dots).and_return(4004 + 8192)
        expect(apu.read(0xFF26)).to eq(0xF0)
      end
    end
  end

  describe '#finish_frame' do
    subject(:apu) { described_class.new(clock:, system_counter:, registers:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock:) }

    # A period of $783 is 1048.576 Hz: 131072 / (2048 - 1923).
    context 'when the second channel plays a tone for a part of 32 of a second' do
      let(:registers) do
        { 0xFF26 => 0x80, 0xFF25 => 0xFF, 0xFF16 => 0x80, 0xFF17 => 0xF0, 0xFF18 => 0x83, 0xFF19 => 0x87 }
      end

      before do
        apu.catch_up
        allow(clock).to receive(:elapsed_dots).and_return(4_194_304 / 32)
        apu.finish_frame
      end

      it 'has the frequency of the documentation' do
        left = apu.samples.each_slice(2).map(&:first)
        rises = left.each_cons(2).count { |before, after| before.negative? && !after.negative? }

        expect(rises).to eq(32)
      end
    end

    context 'when a frame passed' do
      let(:registers) { {} }

      before do
        apu.catch_up
        allow(clock).to receive(:elapsed_dots).and_return(70_224)
        apu.finish_frame
      end

      it('has two numbers for each of the 803 whole samples') { expect(apu.samples.size).to eq(2 * 803) }
    end
  end
end

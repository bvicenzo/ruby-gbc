# frozen_string_literal: true

# The register DIV, at $FF04, and the 16-bit counter that it is the high byte of, which goes up every dot:
# https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf, 5.1
#
# The counter keeps no time of its own: it looks at the clock of the bus, which these examples move with `idle_until`.
RSpec.describe Ruby::Gbc::SystemCounter do
  describe '#value' do
    subject(:counter) { described_class.new(clock: bus, start: 0xABC8) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

    context 'when no time passed' do
      it { expect(counter.value).to eq(0xABC8) }
    end

    context 'when some time passed' do
      it 'goes up by one each dot' do
        expect { bus.idle_until(400) }.to change(counter, :value).by(400)
      end
    end
  end

  describe '#dot_of' do
    subject(:counter) { described_class.new(clock: bus, start: 1000) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

    context 'when the counter was never reset' do
      it('is when the counter has that value') { expect(counter.dot_of(1024)).to eq(24) }
    end

    context 'when the counter was reset' do
      before do
        bus.idle_until(40)
        counter.write(0xFF04, 0)
      end

      it('counts from the reset') { expect(counter.dot_of(1024)).to eq(1064) }
    end
  end

  # What a device computes for a moment that has just passed.
  describe '#value_at' do
    subject(:counter) { described_class.new(clock: bus, start: 1000) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

    before { bus.idle_until(400) }

    it('is the value that the counter had at that dot') { expect(counter.value_at(396)).to eq(1396) }

    it 'is 0 while the counter is held' do
      counter.hold

      expect(counter.value_at(396)).to eq(0)
    end
  end

  # STOP: https://gbdev.io/pandocs/Timer_and_Divider_Registers.html#ff04--div-divider-register
  describe '#hold' do
    subject(:counter) { described_class.new(clock: bus) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

    before { bus.idle_until(1000) }

    it 'takes the counter back to 0, and keeps it there', :aggregate_failures do
      expect { counter.hold }.to change(counter, :value).from(1000).to(0)
      expect { bus.idle_until(5000) }.not_to change(counter, :value)
    end

    it 'has no dot for a value that will not come' do
      counter.hold

      expect(counter.dot_of(1024)).to eq(Ruby::Gbc::NEVER)
    end

    it 'tells the devices once, with the value that the counter had', :aggregate_failures do
      device = instance_double(Ruby::Gbc::Timer, catch_up: nil, counter_reset: nil)
      counter.attach(device)

      2.times { counter.hold }

      expect(device).to have_received(:counter_reset).once
      expect(device).to have_received(:counter_reset).with(1000)
    end
  end

  describe '#release' do
    subject(:counter) { described_class.new(clock: bus) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

    before { bus.idle_until(1000) }

    it 'counts again from 0', :aggregate_failures do
      counter.hold
      bus.idle_until(5000)
      counter.release

      expect(counter.value).to eq(0)
      expect(counter.dot_of(1024)).to eq(6024)
      expect { bus.idle_until(5400) }.to change(counter, :value).to(400)
    end

    it('changes nothing in a counter that is not held') { expect { counter.release }.not_to change(counter, :value) }
  end

  describe '#read' do
    subject(:counter) { described_class.new(clock: bus) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

    # DIV goes up at 16 384 Hz, which is once in 256 dots: https://gbdev.io/pandocs/Timer_and_Divider_Registers.html
    context 'when 256 dots did not pass yet' do
      before { bus.idle_until(252) }

      it { expect(counter.read(0xFF04)).to eq(0) }
    end

    context 'when 256 dots have just passed' do
      before { bus.idle_until(256) }

      it { expect(counter.read(0xFF04)).to eq(1) }
    end

    context 'when it had its highest value, and goes up once more' do
      before { bus.idle_until(65_536) }

      it('starts again from 0') { expect(counter.read(0xFF04)).to eq(0) }
    end
  end

  describe '#write' do
    subject(:counter) { described_class.new(clock: bus) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

    before { bus.idle_until(1000) }

    # "Writing any value to this register resets it to $00": https://gbdev.io/pandocs/Timer_and_Divider_Registers.html
    it 'resets the whole counter, whatever the value', :aggregate_failures do
      counter.write(0xFF04, 0x55)

      expect(counter.value).to eq(0)
      expect(counter.read(0xFF04)).to eq(0)
    end

    it 'tells the devices that follow it, which catch up with the old count first', :aggregate_failures do
      device = instance_double(Ruby::Gbc::Timer, counter_reset: nil)
      allow(device).to receive(:catch_up) { expect(counter.value).to eq(1000) }
      counter.attach(device)

      counter.write(0xFF04, 0x55)

      expect(device).to have_received(:catch_up).ordered
      expect(device).to have_received(:counter_reset).with(1000).ordered
    end
  end

  # The change of speed of the Color: https://gbdev.io/pandocs/CGB_Registers.html#ff4d--spd-cgb-mode-only-prepare-speed-switch
  describe '#change_speed' do
    subject(:counter) { described_class.new(clock: bus) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

    before { bus.idle_until(1000) }

    context 'when the speed is the double from then on' do
      before { counter.change_speed(double: true) { bus.skip(3) } }

      it 'counts from 0 after the block, twice in each dot', :aggregate_failures do
        expect(counter.value).to eq(0)
        expect(counter.value_at(1003 + 100)).to eq(200)
      end

      it('knows when it will have a value') { expect(counter.dot_of(200)).to eq(1003 + 100) }

      it 'counts twice in each dot after a program resets it too' do
        bus.idle_until(2003)
        counter.write(0xFF04, 0)

        expect(counter.value_at(bus.elapsed_dots + 100)).to eq(200)
      end
    end

    context 'when the speed is the normal one again' do
      before { [true, false].each { |double| counter.change_speed(double:) { bus.skip(0) } } }

      it('counts once in each dot') { expect(counter.value_at(1100)).to eq(100) }
    end

    context 'when a device watches the counter' do
      let(:device) { instance_double(Ruby::Gbc::Timer, speed_changed: nil) }

      it 'makes it catch up with the old count, and then tells it which that was', :aggregate_failures do
        allow(device).to receive(:catch_up) { expect(counter.value).to eq(1000) }
        counter.attach(device)
        counter.change_speed(double: true) { bus.skip(3) }

        expect(device).to have_received(:catch_up).ordered
        expect(device).to have_received(:speed_changed).with(1000, double: true).ordered
      end
    end
  end
end

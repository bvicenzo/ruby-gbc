# frozen_string_literal: true

# https://gbdev.io/pandocs/CGB_Registers.html#ff4d--spd-cgb-mode-only-prepare-speed-switch, and, for the pause, the chart
# of https://gbdev.io/pandocs/Reducing_Power_Consumption.html (plans/28-double-speed.md, decisions 3 to 5).
RSpec.describe Ruby::Gbc::Cgb::SpeedSwitch do
  describe '#read' do
    subject(:speed_switch) { described_class.new(bus:, system_counter:, interrupts:, followers: [], picture:) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock: bus) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }
    let(:picture) { instance_double(Ruby::Gbc::Cgb::PausedPicture) }

    context 'when nothing was prepared' do
      it('has 1 only in the bits with no use') { expect(speed_switch.read(0xFF4D)).to eq(0b0111_1110) }
    end

    context 'when a change was prepared' do
      before { speed_switch.write(0xFF4D, 0xFF) }

      it('has the bit 0 on, and the speed is still the normal one') do
        expect(speed_switch.read(0xFF4D)).to eq(0b0111_1111)
      end
    end

    context 'when a change was prepared and given up' do
      before do
        speed_switch.write(0xFF4D, 0x01)
        speed_switch.write(0xFF4D, 0xFE)
      end

      it('has the bit 0 off') { expect(speed_switch.read(0xFF4D)).to eq(0b0111_1110) }
    end

    context 'when the speed changed' do
      before do
        speed_switch.write(0xFF4D, 0x01)
        speed_switch.change(pause: false)
      end

      it('has the bit 7 on, and the bit 0 off') { expect(speed_switch.read(0xFF4D)).to eq(0b1111_1110) }
    end

    context 'when the speed changed twice' do
      before { 2.times { speed_switch.change(pause: false) } }

      it('has the bit 7 off') { expect(speed_switch.read(0xFF4D)).to eq(0b0111_1110) }
    end
  end

  describe '#armed?' do
    subject(:speed_switch) { described_class.new(bus:, system_counter:, interrupts:, followers: [], picture:) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock: bus) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }
    let(:picture) { instance_double(Ruby::Gbc::Cgb::PausedPicture) }

    context 'when nothing was prepared' do
      it { expect(speed_switch).not_to be_armed }
    end

    context 'when a change was prepared' do
      before { speed_switch.write(0xFF4D, 0x01) }

      it('is until the speed changes', :aggregate_failures) do
        expect { speed_switch.change(pause: false) }.to change(speed_switch, :armed?).from(true).to(false)
      end
    end
  end

  describe '#change' do
    subject(:speed_switch) { described_class.new(bus:, system_counter:, interrupts:, followers: [follower], picture:) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock: bus, start: 0x1234) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }
    let(:picture) { instance_double(Ruby::Gbc::Cgb::PausedPicture, pause: nil, go_on: nil) }
    let(:follower) { instance_double(Ruby::Gbc::OamDma, speed_changed: nil) }

    context 'when the speed was the normal one' do
      it 'has 2 dots in each machine cycle after it, and 4 dots pass', :aggregate_failures do
        speed_switch.change(pause: false)
        expect(speed_switch.read(0xFF4D)).to eq(0b1111_1110)
        expect(bus.elapsed_dots).to eq(4)

        bus.idle
        expect(bus.elapsed_dots).to eq(6)
      end

      it 'takes DIV back to 0, and then it goes twice as fast', :aggregate_failures do
        speed_switch.change(pause: false)
        expect(system_counter.value).to eq(0)

        expect { bus.idle }.to change(system_counter, :value).to(4)
      end

      it 'tells who follows the speed' do
        speed_switch.change(pause: false)

        expect(follower).to have_received(:speed_changed).with(double: true)
      end
    end

    context 'when the speed was the double' do
      before { speed_switch.change(pause: false) }

      it 'has 4 dots in each machine cycle after it, and 1 dot passes', :aggregate_failures do
        speed_switch.change(pause: false)
        expect(speed_switch.read(0xFF4D)).to eq(0b0111_1110)
        expect(bus.elapsed_dots).to eq(4 + 1)

        bus.idle
        expect(bus.elapsed_dots).to eq(5 + 4)
      end

      it 'takes DIV back to 0, and then it goes at the usual rate' do
        speed_switch.change(pause: false)

        expect { bus.idle }.to change(system_counter, :value).from(0).to(4)
      end

      it 'tells who follows the speed' do
        speed_switch.change(pause: false)

        expect(follower).to have_received(:speed_changed).with(double: false)
      end
    end

    context 'when there is no pause' do
      it 'has nothing to wait for', :aggregate_failures do
        speed_switch.change(pause: false)

        expect(speed_switch.deadline).to eq(Ruby::Gbc::NEVER)
        expect(picture).not_to have_received(:pause)
      end
    end

    context 'when there is a pause' do
      it 'waits for 32 768 machine cycles at the new speed', :aggregate_failures do
        speed_switch.change(pause: true)

        expect(speed_switch.deadline).to eq(4 + 65_536)
        expect(interrupts.next_deadline).to eq(4 + 65_536)
        expect(picture).to have_received(:pause).with(4, 4 + 65_536)
      end
    end
  end

  describe '#catch_up' do
    subject(:speed_switch) { described_class.new(bus:, system_counter:, interrupts:, followers: [], picture:) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock: bus) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }
    let(:picture) { instance_double(Ruby::Gbc::Cgb::PausedPicture, pause: nil) }

    before { speed_switch.change(pause: true) }

    context 'when the pause is not over' do
      it { expect { speed_switch.catch_up(4 + 65_535) }.not_to change(speed_switch, :pause_over?).from(false) }
    end

    context 'when the pause is over' do
      before { bus.idle_until(4 + 65_536) }

      it 'lets the CPU go on, and waits for nothing else', :aggregate_failures do
        expect { speed_switch.catch_up }.to change(speed_switch, :pause_over?).to(true)
        expect(interrupts.next_deadline).to eq(Ruby::Gbc::NEVER)
      end
    end
  end

  describe '#end_pause' do
    subject(:speed_switch) { described_class.new(bus:, system_counter:, interrupts:, followers: [], picture:) }

    let(:bus) { Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge)) }
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock: bus) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }
    let(:picture) { instance_double(Ruby::Gbc::Cgb::PausedPicture, pause: nil, go_on: nil) }

    # The CPU was in a HALT that a program asked for.
    context 'when there is no pause' do
      it 'leaves the picture alone' do
        speed_switch.end_pause

        expect(picture).not_to have_received(:go_on)
      end
    end

    context 'when an interrupt comes before the pause is over' do
      before do
        speed_switch.change(pause: true)
        bus.idle_until(1000)
      end

      it 'gives the picture back, and waits for nothing else', :aggregate_failures do
        speed_switch.end_pause

        expect(picture).to have_received(:go_on).with(1000)
        expect(interrupts.next_deadline).to eq(Ruby::Gbc::NEVER)
      end
    end

    context 'when the pause is over' do
      before do
        speed_switch.change(pause: true)
        speed_switch.catch_up(70_000)
      end

      it 'has no pause any more' do
        expect { speed_switch.end_pause }.to change(speed_switch, :pause_over?).to(false)
      end
    end
  end
end

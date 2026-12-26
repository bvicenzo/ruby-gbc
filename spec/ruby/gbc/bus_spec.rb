# frozen_string_literal: true

# The ranges: https://gbdev.io/pandocs/Memory_Map.html. A machine cycle is 4 dots in normal speed:
# https://gbdev.io/pandocs/Rendering.html.
#
# Not facts about the hardware, but choices of plans/02-bus-and-clock.md: RAM starts with zeros (decision 2), an access
# falls at the end of its machine cycle (decision 1), and $8000-$9FFF and $FE00-$FEFF answer $FF until a PPU connects its
# memories.
RSpec.describe Ruby::Gbc::Bus do
  describe '#elapsed_dots' do
    subject(:bus) { described_class.new(mapper:) }

    let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

    it('starts at zero') { expect(bus.elapsed_dots).to eq(0) }
  end

  describe '#idle' do
    subject(:bus) { described_class.new(mapper:) }

    let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

    it('lets one machine cycle pass') { expect { bus.idle }.to change(bus, :elapsed_dots).by(4) }

    it('creates no object') { expect { bus.idle }.to allocate_nothing }
  end

  describe '#rest' do
    subject(:bus) { described_class.new(mapper:) }

    let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

    it('lets one machine cycle pass') { expect { bus.rest }.to change(bus, :elapsed_dots).by(4) }
  end

  describe '#idle_until' do
    subject(:bus) { described_class.new(mapper:) }

    let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

    before { bus.idle }

    context 'when the time has passed' do
      it('lets no time pass') { expect { bus.idle_until(3) }.not_to change(bus, :elapsed_dots) }
    end

    context 'when the time is now' do
      it('lets no time pass') { expect { bus.idle_until(4) }.not_to change(bus, :elapsed_dots) }
    end

    # The CPU does nothing in less than a machine cycle.
    context 'when the time is in the middle of a machine cycle' do
      it('goes to the end of that cycle') { expect { bus.idle_until(9) }.to change(bus, :elapsed_dots).to(12) }
    end

    context 'when the time is at the end of a machine cycle' do
      it('goes to it') { expect { bus.idle_until(12) }.to change(bus, :elapsed_dots).to(12) }
    end
  end

  describe '#connect' do
    subject(:bus) { described_class.new(mapper:) }

    let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }
    let(:device) { instance_double(Ruby::Gbc::Bus::Unmapped, read: 0x42, write: nil) }

    context 'when an address is $FEFF, just before the I/O registers' do
      it 'refuses it, because no device could answer there' do
        expect { bus.connect([0xFEFF], device) }.to raise_error(ArgumentError, 'no device can answer at $FEFF')
      end
    end

    context 'when an address is $FF80, the first of high RAM' do
      it 'refuses it, because no device could answer there' do
        expect { bus.connect([0xFF80], device) }.to raise_error(ArgumentError, 'no device can answer at $FF80')
      end
    end

    context 'when an address is $FFFE, the last of high RAM' do
      it 'refuses it, because no device could answer there' do
        expect { bus.connect([0xFFFE], device) }.to raise_error(ArgumentError, 'no device can answer at $FFFE')
      end
    end

    context 'when an address is $10000, past the last address' do
      it 'refuses it, because no device could answer there' do
        expect { bus.connect([0x10000], device) }.to raise_error(ArgumentError, 'no device can answer at $10000')
      end
    end

    context 'when only one of the addresses is refused' do
      it 'connects none of them', :aggregate_failures do
        expect { bus.connect([0xFF05, 0xFF80], device) }.to raise_error(ArgumentError)

        expect(bus.read(0xFF05)).to eq(0xFF)
      end
    end

    context 'when the address is $FF00, the first of the I/O registers' do
      before { bus.connect([0xFF00], device) }

      it 'sends the reads and the writes of that address to the device', :aggregate_failures do
        bus.write(0xFF00, 0x12)

        expect(bus.read(0xFF00)).to eq(0x42)
        expect(device).to have_received(:read).with(0xFF00)
        expect(device).to have_received(:write).with(0xFF00, 0x12)
      end
    end

    context 'when the address is $FF7F, the last of the I/O registers' do
      before { bus.connect([0xFF7F], device) }

      it 'sends the reads and the writes of that address to the device', :aggregate_failures do
        bus.write(0xFF7F, 0x12)

        expect(bus.read(0xFF7F)).to eq(0x42)
        expect(device).to have_received(:read).with(0xFF7F)
        expect(device).to have_received(:write).with(0xFF7F, 0x12)
      end
    end

    context 'when the address is $FFFF, the interrupt enable register' do
      before { bus.connect([0xFFFF], device) }

      it 'sends the reads and the writes of that address to the device', :aggregate_failures do
        bus.write(0xFFFF, 0x12)

        expect(bus.read(0xFFFF)).to eq(0x42)
        expect(device).to have_received(:read).with(0xFFFF)
        expect(device).to have_received(:write).with(0xFFFF, 0x12)
      end
    end

    context 'when the device has a range of addresses' do
      before { bus.connect(0xFF04..0xFF07, device) }

      it 'answers for all of them, and for no other', :aggregate_failures do
        expect(bus.read(0xFF03)).to eq(0xFF)
        expect(bus.read(0xFF04)).to eq(0x42)
        expect(bus.read(0xFF07)).to eq(0x42)
        expect(bus.read(0xFF08)).to eq(0xFF)
      end
    end
  end

  # https://gbdev.io/pandocs/CGB_Registers.html#ff4d--spd-cgb-mode-only-prepare-speed-switch
  describe '#disconnect' do
    subject(:bus) { described_class.new(mapper: instance_double(Ruby::Gbc::Mappers::RomAndRam)) }

    let(:device) { instance_double(Ruby::Gbc::Bus::Unmapped, read: 0x42, write: nil) }

    before { bus.connect(0xFF04..0xFF07, device) }

    it 'leaves nobody at the addresses, and the others as they were' do
      bus.disconnect([0xFF05, 0xFF06])

      expect((0xFF04..0xFF07).map { |address| bus.read(address) }).to eq([0x42, 0xFF, 0xFF, 0x42])
    end
  end

  describe '#mapper=' do
    subject(:bus) { described_class.new(mapper: instance_double(Ruby::Gbc::Mappers::RomAndRam, read_rom: 0x12)) }

    let(:other_mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam, read_rom: 0x34) }

    it 'puts another in the place of the cartridge' do
      expect { bus.mapper = other_mapper }.to change { bus.read(0x0000) }.from(0x12).to(0x34)
    end
  end

  describe '#speed_changed' do
    subject(:bus) { described_class.new(mapper: instance_double(Ruby::Gbc::Mappers::RomAndRam)) }

    context 'when the speed is the double' do
      before { bus.speed_changed(double: true) }

      it('has 2 dots in a machine cycle') { expect { bus.read(0xFF80) }.to change(bus, :elapsed_dots).by(2) }

      it('says when the next access ends') { expect(bus.next_access_dot).to eq(2) }
    end

    context 'when the speed is the normal one again' do
      before { [true, false].each { |double| bus.speed_changed(double:) } }

      it('has 4 dots in a machine cycle') { expect { bus.read(0xFF80) }.to change(bus, :elapsed_dots).by(4) }

      it('says when the next access ends') { expect(bus.next_access_dot).to eq(4) }
    end
  end

  describe '#skip' do
    subject(:bus) { described_class.new(mapper: instance_double(Ruby::Gbc::Mappers::RomAndRam)) }

    it('lets any number of dots pass') { expect { bus.skip(3) }.to change(bus, :elapsed_dots).by(3) }
  end

  describe '#connect_picture_memories' do
    subject(:bus) { described_class.new(mapper: instance_double(Ruby::Gbc::Mappers::RomAndRam)) }

    let(:video_memory) { instance_double(Ruby::Gbc::Ppu::VideoMemory, read: 0x12, write: nil) }
    let(:object_memory) { instance_double(Ruby::Gbc::Ppu::ObjectMemory, read: 0x34, write: nil) }

    before { bus.connect_picture_memories(video_memory:, object_memory:) }

    it 'makes video RAM answer from $8000 to $9FFF', :aggregate_failures do
      expect([bus.read(0x8000), bus.read(0x9FFF)]).to eq([0x12, 0x12])
      bus.write(0x9FFF, 0x56)
      expect(video_memory).to have_received(:write).with(0x9FFF, 0x56)
    end

    it 'makes object memory answer from $FE00 to $FEFF, with the area after it', :aggregate_failures do
      expect([bus.read(0xFE00), bus.read(0xFEFF)]).to eq([0x34, 0x34])
      bus.write(0xFEFF, 0x56)
      expect(object_memory).to have_received(:write).with(0xFEFF, 0x56)
    end
  end

  # Only on the Color. Writing 0 maps bank 1 (https://gbdev.io/pandocs/CGB_Registers.html#ff70--wbk-cgb-mode-only-wram-bank).
  describe '#select_work_ram_bank' do
    subject(:bus) { described_class.new(mapper: instance_double(Ruby::Gbc::Mappers::RomAndRam), work_ram_banks: 8) }

    before do
      bus.write(0xC000, 0x10)
      bus.write(0xD000, 0x11)
      bus.select_work_ram_bank(7)
      bus.write(0xDFFF, 0x17)
    end

    context 'when the bank is 0' do
      it 'shows bank 1', :aggregate_failures do
        bus.select_work_ram_bank(0)

        expect(bus.read(0xD000)).to eq(0x11)
        expect(bus.read(0xDFFF)).to eq(0x00)
      end
    end

    context 'when the bank is 1' do
      it 'shows it from $D000 on, and in the echo', :aggregate_failures do
        bus.select_work_ram_bank(1)

        expect(bus.read(0xD000)).to eq(0x11)
        expect(bus.read(0xF000)).to eq(0x11)
      end
    end

    context 'when the bank is 7, the last' do
      it 'shows it from $D000 on, and leaves bank 0 where it is', :aggregate_failures do
        expect(bus.read(0xD000)).to eq(0x00)
        expect(bus.read(0xDFFF)).to eq(0x17)
        expect(bus.read(0xC000)).to eq(0x10)
      end
    end
  end

  describe '#read' do
    subject(:bus) { described_class.new(mapper:) }

    context 'when the address is $0000, the first of ROM bank 0' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      before { allow(mapper).to receive(:read_rom).with(0x0000).and_return(0x42) }

      it('reads the cartridge') { expect(bus.read(0x0000)).to eq(0x42) }
    end

    context 'when the address is $3FFF, the last of ROM bank 0' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      before { allow(mapper).to receive(:read_rom).with(0x3FFF).and_return(0x42) }

      it('reads the cartridge') { expect(bus.read(0x3FFF)).to eq(0x42) }
    end

    context 'when the address is $4000, the first of the switchable ROM bank' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      before { allow(mapper).to receive(:read_rom).with(0x4000).and_return(0x42) }

      it('reads the cartridge') { expect(bus.read(0x4000)).to eq(0x42) }
    end

    context 'when the address is $7FFF, the last of the switchable ROM bank' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      before { allow(mapper).to receive(:read_rom).with(0x7FFF).and_return(0x42) }

      it('reads the cartridge') { expect(bus.read(0x7FFF)).to eq(0x42) }
    end

    context 'when the address is $8000, the first of video RAM' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      before { bus.write(0x8000, 0x12) }

      it('finds nothing') { expect(bus.read(0x8000)).to eq(0xFF) }
    end

    context 'when the address is $9FFF, the last of video RAM' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      before { bus.write(0x9FFF, 0x12) }

      it('finds nothing') { expect(bus.read(0x9FFF)).to eq(0xFF) }
    end

    context 'when the address is $A000, the first of cartridge RAM' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      before { allow(mapper).to receive(:read_ram).with(0xA000).and_return(0x42) }

      it('reads the cartridge') { expect(bus.read(0xA000)).to eq(0x42) }
    end

    context 'when the address is $BFFF, the last of cartridge RAM' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      before { allow(mapper).to receive(:read_ram).with(0xBFFF).and_return(0x42) }

      it('reads the cartridge') { expect(bus.read(0xBFFF)).to eq(0x42) }
    end

    context 'when the address is $C000, the first of work RAM bank 0' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      it 'reads zero, and then what was written', :aggregate_failures do
        expect(bus.read(0xC000)).to eq(0x00)

        bus.write(0xC000, 0x12)

        expect(bus.read(0xC000)).to eq(0x12)
      end
    end

    context 'when the address is $CFFF, the last of work RAM bank 0' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      it 'reads zero, and then what was written', :aggregate_failures do
        expect(bus.read(0xCFFF)).to eq(0x00)

        bus.write(0xCFFF, 0x12)

        expect(bus.read(0xCFFF)).to eq(0x12)
      end
    end

    context 'when the address is $D000, the first of work RAM bank 1' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      it 'reads zero, and then what was written', :aggregate_failures do
        expect(bus.read(0xD000)).to eq(0x00)

        bus.write(0xD000, 0x12)

        expect(bus.read(0xD000)).to eq(0x12)
      end
    end

    context 'when the address is $DFFF, the last of work RAM bank 1' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      it 'reads zero, and then what was written', :aggregate_failures do
        expect(bus.read(0xDFFF)).to eq(0x00)

        bus.write(0xDFFF, 0x12)

        expect(bus.read(0xDFFF)).to eq(0x12)
      end
    end

    context 'when the address is $E000, the first of the echo of bank 0' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      before { bus.write(0xC000, 0x12) }

      it('reads what is at $C000') { expect(bus.read(0xE000)).to eq(0x12) }
    end

    context 'when the address is $EFFF, the last of the echo of bank 0' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      before { bus.write(0xCFFF, 0x12) }

      it('reads what is at $CFFF') { expect(bus.read(0xEFFF)).to eq(0x12) }
    end

    context 'when the address is $F000, the first of the echo of bank 1' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      before { bus.write(0xD000, 0x12) }

      it('reads what is at $D000') { expect(bus.read(0xF000)).to eq(0x12) }
    end

    context 'when the address is $FDFF, the last of the echo' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      before { bus.write(0xDDFF, 0x12) }

      it('reads what is at $DDFF') { expect(bus.read(0xFDFF)).to eq(0x12) }
    end

    context 'when the address is $FE00, the first of object memory' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      before { bus.write(0xFE00, 0x12) }

      it('finds nothing') { expect(bus.read(0xFE00)).to eq(0xFF) }
    end

    context 'when the address is $FE9F, the last of object memory' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      before { bus.write(0xFE9F, 0x12) }

      it('finds nothing') { expect(bus.read(0xFE9F)).to eq(0xFF) }
    end

    context 'when the address is $FEA0, the first of the area that cannot be used' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      before { bus.write(0xFEA0, 0x12) }

      it('finds nothing') { expect(bus.read(0xFEA0)).to eq(0xFF) }
    end

    context 'when the address is $FEFF, the last of the area that cannot be used' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      before { bus.write(0xFEFF, 0x12) }

      it('finds nothing') { expect(bus.read(0xFEFF)).to eq(0xFF) }
    end

    context 'when the address is $FF00, an I/O register with no device, the first' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      before { bus.write(0xFF00, 0x12) }

      it('finds nothing') { expect(bus.read(0xFF00)).to eq(0xFF) }
    end

    context 'when the address is $FF7F, an I/O register with no device, the last' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      before { bus.write(0xFF7F, 0x12) }

      it('finds nothing') { expect(bus.read(0xFF7F)).to eq(0xFF) }
    end

    context 'when the address is $FF80, the first of high RAM' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      it 'reads zero, and then what was written', :aggregate_failures do
        expect(bus.read(0xFF80)).to eq(0x00)

        bus.write(0xFF80, 0x12)

        expect(bus.read(0xFF80)).to eq(0x12)
      end
    end

    context 'when the address is $FFFE, the last of high RAM' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      it 'reads zero, and then what was written', :aggregate_failures do
        expect(bus.read(0xFFFE)).to eq(0x00)

        bus.write(0xFFFE, 0x12)

        expect(bus.read(0xFFFE)).to eq(0x12)
      end
    end

    context 'when the address is $FFFF, the interrupt enable register with no device' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      before { bus.write(0xFFFF, 0x12) }

      it('finds nothing') { expect(bus.read(0xFFFF)).to eq(0xFF) }
    end

    context 'when a device looks at the clock during the access' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }
      let(:device) { instance_double(Ruby::Gbc::Bus::Unmapped) }

      before do
        allow(device).to receive(:read) { bus.elapsed_dots }
        bus.connect([0xFF04], device)
      end

      it('sees the end of the machine cycle') { expect(bus.read(0xFF04)).to eq(4) }
    end

    context 'when every address is read' do
      let(:mapper) { Ruby::Gbc::Mappers.build(cartridge) }
      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(type: 0x08)) }

      it 'lets one machine cycle pass for each' do
        expect { 0x0000.upto(0xFFFF) { |address| bus.read(address) } }.to change(bus, :elapsed_dots).by(4 * 0x10000)
      end

      it 'creates no object' do
        expect { 0x0000.upto(0xFFFF) { |address| bus.read(address) } }.to allocate_nothing
      end
    end
  end

  describe '#peek' do
    subject(:bus) { described_class.new(mapper:) }

    context 'when the address is in work RAM' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      before { bus.write(0xC000, 0x12) }

      it 'gives the byte, and lets no time pass', :aggregate_failures do
        expect(bus.peek(0xC000)).to eq(0x12)
        expect { bus.peek(0xC000) }.not_to change(bus, :elapsed_dots)
      end
    end

    context 'when a device looks at the clock during the access' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }
      let(:device) { instance_double(Ruby::Gbc::Bus::Unmapped) }

      before do
        allow(device).to receive(:read) { throw :clock_seen, bus.elapsed_dots }
        bus.connect([0xFF04], device)
        bus.idle
      end

      it('sees the present time') { expect { bus.peek(0xFF04) }.to throw_symbol(:clock_seen, 4) }
    end
  end

  describe '#peek_next' do
    subject(:bus) { described_class.new(mapper:) }

    let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

    context 'when the address is in work RAM' do
      before { bus.write(0xC000, 0x12) }

      it 'gives the byte, and lets no time pass', :aggregate_failures do
        expect(bus.peek_next(0xC000)).to eq(0x12)
        expect { bus.peek_next(0xC000) }.not_to change(bus, :elapsed_dots)
      end
    end

    context 'when a device looks at the clock during the access' do
      let(:device) { instance_double(Ruby::Gbc::Bus::Unmapped) }

      before do
        allow(device).to receive(:read) { throw :clock_seen, bus.elapsed_dots }
        bus.connect([0xFF04], device)
        bus.idle
      end

      it('sees the end of the next access') { expect { bus.peek_next(0xFF04) }.to throw_symbol(:clock_seen, 8) }
    end

    # The copy starts a machine cycle after the write, and the CPU then reads the byte that the DMA moves
    # (https://gbdev.io/pandocs/OAM_DMA_Transfer.html).
    context 'when an OAM DMA copies its first byte during the access' do
      let(:shared_bus) { ScreenlessBus.with({ 0xC000 => [0x12], 0xD000 => [0x34] }) }

      before do
        shared_bus.write(0xFF46, 0xC0)
        shared_bus.idle
      end

      it('gives that byte') { expect(shared_bus.peek_next(0xD000)).to eq(0x12) }
    end
  end

  describe '#write' do
    subject(:bus) { described_class.new(mapper:) }

    context 'when the address is $0000, the first of ROM bank 0' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam, write_rom: nil) }

      it 'writes to the cartridge' do
        bus.write(0x0000, 0x12)

        expect(mapper).to have_received(:write_rom).with(0x0000, 0x12)
      end
    end

    context 'when the address is $3FFF, the last of ROM bank 0' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam, write_rom: nil) }

      it 'writes to the cartridge' do
        bus.write(0x3FFF, 0x12)

        expect(mapper).to have_received(:write_rom).with(0x3FFF, 0x12)
      end
    end

    context 'when the address is $4000, the first of the switchable ROM bank' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam, write_rom: nil) }

      it 'writes to the cartridge' do
        bus.write(0x4000, 0x12)

        expect(mapper).to have_received(:write_rom).with(0x4000, 0x12)
      end
    end

    context 'when the address is $7FFF, the last of the switchable ROM bank' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam, write_rom: nil) }

      it 'writes to the cartridge' do
        bus.write(0x7FFF, 0x12)

        expect(mapper).to have_received(:write_rom).with(0x7FFF, 0x12)
      end
    end

    context 'when the address is $A000, the first of cartridge RAM' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam, write_ram: nil) }

      it 'writes to the cartridge' do
        bus.write(0xA000, 0x12)

        expect(mapper).to have_received(:write_ram).with(0xA000, 0x12)
      end
    end

    context 'when the address is $BFFF, the last of cartridge RAM' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam, write_ram: nil) }

      it 'writes to the cartridge' do
        bus.write(0xBFFF, 0x12)

        expect(mapper).to have_received(:write_ram).with(0xBFFF, 0x12)
      end
    end

    context 'when the address is in work RAM' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      it 'changes no other address', :aggregate_failures do
        bus.write(0xC800, 0x12)

        expect(bus.read(0xC7FF)).to eq(0x00)
        expect(bus.read(0xC801)).to eq(0x00)
        expect(bus.read(0xD800)).to eq(0x00)
      end
    end

    context 'when the address is $E000, the first of the echo of bank 0' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      it 'writes at $C000' do
        bus.write(0xE000, 0x12)

        expect(bus.read(0xC000)).to eq(0x12)
      end
    end

    context 'when the address is $EFFF, the last of the echo of bank 0' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      it 'writes at $CFFF' do
        bus.write(0xEFFF, 0x12)

        expect(bus.read(0xCFFF)).to eq(0x12)
      end
    end

    context 'when the address is $F000, the first of the echo of bank 1' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      it 'writes at $D000' do
        bus.write(0xF000, 0x12)

        expect(bus.read(0xD000)).to eq(0x12)
      end
    end

    context 'when the address is $FDFF, the last of the echo' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      it 'writes at $DDFF' do
        bus.write(0xFDFF, 0x12)

        expect(bus.read(0xDDFF)).to eq(0x12)
      end
    end

    context 'when the address is $FE00, just past the echo' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }

      it 'leaves $DE00 as it was' do
        bus.write(0xFE00, 0x12)

        expect(bus.read(0xDE00)).to eq(0x00)
      end
    end

    context 'when a device looks at the clock during the access' do
      let(:mapper) { instance_double(Ruby::Gbc::Mappers::RomAndRam) }
      let(:device) { instance_double(Ruby::Gbc::Bus::Unmapped) }

      before do
        allow(device).to receive(:write) { throw :clock_seen, bus.elapsed_dots }
        bus.connect([0xFF04], device)
      end

      it('sees the end of the machine cycle') { expect { bus.write(0xFF04, 0x12) }.to throw_symbol(:clock_seen, 4) }
    end

    context 'when every address is written' do
      let(:mapper) { Ruby::Gbc::Mappers.build(cartridge) }
      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(type: 0x08)) }

      it 'lets one machine cycle pass for each' do
        expect { 0x0000.upto(0xFFFF) { |address| bus.write(address, 0x12) } }
          .to change(bus, :elapsed_dots).by(4 * 0x10000)
      end

      it 'creates no object' do
        expect { 0x0000.upto(0xFFFF) { |address| bus.write(address, 0x12) } }.to allocate_nothing
      end
    end
  end
end

# frozen_string_literal: true

# https://gbdev.io/pandocs/CGB_Registers.html
RSpec.describe Ruby::Gbc::Cgb do
  # https://gbdev.io/pandocs/Power_Up_Sequence.html#cpu-registers, the column CGB.
  describe '.registers_after_boot' do
    let(:header) { Ruby::Gbc::Cartridge::Header.parse(RomImage.build(cgb_flag: 0xC0)) }

    it 'tells the game that this is a Color, with $11 in the accumulator' do
      expect(described_class.registers_after_boot(header)).to eq(
        Ruby::Gbc::Cpu::Registers.new(
          accumulator: 0x11,
          flags: 0x80,
          register_b: 0x00,
          register_c: 0x00,
          register_d: 0xFF,
          register_e: 0x56,
          register_h: 0x00,
          register_l: 0x0D,
          stack_pointer: 0xFFFE,
          program_counter: 0x0100
        )
      )
    end
  end

  # "the boot ROMs unpack the Nintendo logo to VRAM like the monochrome models"
  # (https://gbdev.io/pandocs/Power_Up_Sequence.html). SameBoy's leaves the same bytes.
  describe '.video_memory_after_boot' do
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(cgb_flag: 0x80)) }

    it 'has the tiles of the logo, and does not put them on the screen' do
      expect(described_class.video_memory_after_boot(cartridge)).to eq(Ruby::Gbc::Dmg::BootLogo.tiles(cartridge.rom))
    end
  end

  # Gambatte's `ch1_init_pos_*` say where the wave is, on a Color of revision C.
  describe '.sound_after_boot' do
    let(:apu) { described_class.sound_after_boot(clock:, system_counter:) }

    let(:clock) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 0) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock:) }

    # https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers
    it 'leaves the first channel on, and silent', :aggregate_failures do
      expect(apu.read(0xFF26)).to eq(0xF1)
      expect(apu.level_of(0)).to eq(0)
    end

    # "On the Game Boy Color, the values are consistently" these:
    # https://gbdev.gg8.se/wiki/articles/Gameboy_sound_hardware
    it 'leaves the bytes of the wave all off and all on, in turns' do
      expect((0xFF30..0xFF3F).map { |address| apu.read(address) }).to eq([0x00, 0xFF] * 8)
    end

    # The third channel, which the DMG would not let a program read during a note.
    it 'has the channels of the Color' do
      { 0xFF30 => 0x12, 0xFF31 => 0x12, 0xFF1A => 0x80, 0xFF1E => 0x87 }
        .each { |address, value| apu.write(address, value) }

      expect(apu.read(0xFF35)).to eq(0x12)
    end
  end

  # What each reads after $00 and after $FF are written, as in Mooneye's `bits/unused_hwio-C`
  # (https://github.com/Gekkio/mooneye-test-suite/blob/main/misc/bits/unused_hwio-C.s), but in CGB Mode.
  describe '.own_registers' do
    let(:registers) { described_class.own_registers(bus:, ppu:, apu:, speed_switch:, video_dma:) }

    let(:bus) { instance_double(Ruby::Gbc::Bus, elapsed_dots: 1000, select_work_ram_bank: nil, bank_changed: nil) }
    let(:speed_switch) { instance_double(described_class::SpeedSwitch, read: 0x7E, write: nil) }
    let(:video_dma) { instance_double(described_class::VideoDma, read: 0xFF, write: nil) }
    let(:apu) { instance_double(Ruby::Gbc::Apu, level_of: 0) }
    let(:ppu) { instance_double(Ruby::Gbc::Ppu, video_memory:, renderer:, timing:) }
    let(:video_memory) { instance_double(Ruby::Gbc::Ppu::VideoMemory, select_bank: nil) }
    let(:renderer) do
      instance_double(described_class::Renderer, change_background_colour: nil, change_object_colour: nil)
    end
    let(:timing) { instance_double(described_class::FrameTiming, palettes_accessible?: true) }

    context 'when nothing was written' do
      # https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers, and the values of the undocumented ones.
      it 'has what the boot ROM leaves' do
        expect(registers.to_h { |address, register| [address, register.read(address)] }).to eq(
          0xFF4D => 0x7E,
          0xFF4F => 0xFE,
          0xFF51 => 0xFF,
          0xFF52 => 0xFF,
          0xFF53 => 0xFF,
          0xFF54 => 0xFF,
          0xFF55 => 0xFF,
          0xFF56 => 0x3E,
          0xFF68 => 0x40,
          0xFF69 => 0xFF,
          0xFF6A => 0x40,
          0xFF6B => 0x00,
          0xFF6C => 0xFE,
          0xFF70 => 0xF8,
          0xFF72 => 0x00,
          0xFF73 => 0x00,
          0xFF74 => 0x00,
          0xFF75 => 0x8F,
          0xFF76 => 0x00,
          0xFF77 => 0x00
        )
      end
    end

    context 'when all the bits are written' do
      before { registers.each { |address, register| register.write(address, 0xFF) } }

      it 'keeps those that a program can change' do
        expect(registers.to_h { |address, register| [address, register.read(address)] }).to eq(
          0xFF4D => 0x7E,
          0xFF4F => 0xFF,
          0xFF51 => 0xFF,
          0xFF52 => 0xFF,
          0xFF53 => 0xFF,
          0xFF54 => 0xFF,
          0xFF55 => 0xFF,
          0xFF56 => 0xFF,
          0xFF68 => 0xC0,
          0xFF69 => 0xFF,
          0xFF6A => 0xC0,
          0xFF6B => 0x00,
          0xFF6C => 0xFF,
          0xFF70 => 0xFF,
          0xFF72 => 0xFF,
          0xFF73 => 0xFF,
          0xFF74 => 0xFF,
          0xFF75 => 0xFF,
          0xFF76 => 0x00,
          0xFF77 => 0x00
        )
      end

      it 'changes the banks of both memories', :aggregate_failures do
        expect(video_memory).to have_received(:select_bank).with(1)
        expect(bus).to have_received(:select_work_ram_bank).with(7)
      end

      # The bus tells it itself when the bank is that of work RAM.
      it('tells whoever copies from video RAM') { expect(bus).to have_received(:bank_changed).once }

      it('prepares a change of speed') { expect(speed_switch).to have_received(:write).with(0xFF4D, 0xFF) }

      it('starts a DMA to video RAM') { expect(video_dma).to have_received(:write).with(0xFF55, 0xFF) }

      # The last byte of each palette memory, whose last bit has no use.
      it 'changes the colours of the picture', :aggregate_failures do
        expect(renderer).to have_received(:change_background_colour).with(1000, 31, 0x7FFF)
        expect(renderer).to have_received(:change_object_colour).with(1000, 31, 0x7F00)
      end
    end
  end

  # https://gbdev.io/pandocs/CGB_Registers.html#ff4c--sys-cgb-mode-only-cpu-mode-select, and for the bit 3
  # https://github.com/LIJI32/SameBoy/blob/master/Core/memory.c, GB_IO_KEY0.
  describe '.mode_chosen_in' do
    let(:registers) { described_class.boot_registers.each_value { |register| register.write(0xFF4C, mode) } }

    context 'when the boot ROM wrote the flag of a game of the Color' do
      let(:mode) { 0xC0 }

      it { expect(described_class.mode_chosen_in(registers)).to eq(described_class) }
    end

    context 'when the boot ROM wrote that the game is of the original' do
      let(:mode) { 0x04 }

      it { expect(described_class.mode_chosen_in(registers)).to eq(described_class::NonCgbMode) }
    end

    context 'when the boot ROM wrote the bit of the mode with no name' do
      let(:mode) { 0x08 }

      it { expect(described_class.mode_chosen_in(registers)).to eq(described_class::NonCgbMode) }
    end
  end

  describe '.oam_dma' do
    let(:bus) { Ruby::Gbc::Bus.new(mapper: instance_double(Ruby::Gbc::Mappers::RomAndRam)) }
    let(:object_memory) { instance_double(Ruby::Gbc::Ppu::ObjectMemory) }

    # https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers
    it('has in its register what the boot ROM leaves') do
      expect(described_class.oam_dma(bus:, object_memory:).read(0xFF46)).to eq(0x00)
    end
  end

  describe '.speed_switch' do
    let(:bus) { Ruby::Gbc::Bus.new(mapper: instance_double(Ruby::Gbc::Mappers::RomAndRam)) }
    let(:system_counter) { Ruby::Gbc::SystemCounter.new(clock: bus) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }
    let(:cpu) { instance_double(Ruby::Gbc::Cpu, speed_changed: nil) }
    let(:oam_dma) { instance_double(described_class::OamDma, speed_changed: nil) }
    let(:video_dma) { instance_double(described_class::VideoDma, speed_changed: nil) }
    let(:ppu) { instance_double(Ruby::Gbc::Ppu, timing:, renderer:, stat:) }
    let(:timing) { instance_double(described_class::FrameTiming, speed_changed: nil) }
    let(:renderer) { instance_double(described_class::Renderer, speed_changed: nil) }
    let(:stat) { instance_double(described_class::StatInterrupt, speed_changed: nil) }

    it 'tells the CPU, both DMAs and the parts of the PPU when the speed changes' do
      described_class
        .speed_switch(cpu:, ppu:, oam_dma:, video_dma:, bus:, system_counter:, interrupts:)
        .change(pause: false)

      expect([cpu, oam_dma, video_dma, timing, renderer, stat])
        .to all(have_received(:speed_changed).with(double: true))
    end
  end

  describe '.video_dma' do
    let(:bus) { Ruby::Gbc::Bus.new(mapper: instance_double(Ruby::Gbc::Mappers::RomAndRam)) }
    let(:interrupts) { Ruby::Gbc::InterruptController.new }
    let(:oam_dma) { instance_double(described_class::OamDma) }
    let(:ppu) { instance_double(Ruby::Gbc::Ppu, timing:, video_memory:) }
    let(:timing) { described_class::FrameTiming.new(position: 0, renderer: FixedLineEnds.new) }
    let(:video_memory) { instance_double(Ruby::Gbc::Ppu::VideoMemory) }

    # An HDMA that waits copies a block when the LCD goes off.
    it 'follows the LCD' do
      dma = described_class.video_dma(bus:, interrupts:, ppu:, oam_dma:)
      dma.write(0xFF55, 0x81)

      expect { timing.stop }.to change(dma, :requested?).from(false).to(true)
    end
  end
end

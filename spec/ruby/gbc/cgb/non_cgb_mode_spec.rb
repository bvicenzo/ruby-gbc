# frozen_string_literal: true

# https://gbdev.io/pandocs/CGB_Registers.html#unlocking-enhancements--compatibility-mode
RSpec.describe Ruby::Gbc::Cgb::NonCgbMode do
  # https://gbdev.io/pandocs/Power_Up_Sequence.html#cpu-registers, the column CGB (DMG mode) and its notes. The titles
  # "A" and "C" have the sums $41 and $43, and Nintendo is the licensee $01.
  describe '.registers_after_boot' do
    let(:header) { Ruby::Gbc::Cartridge::Header.parse(image) }

    context 'when the game is not of Nintendo' do
      let(:image) { RomImage.build(title: 'C') }

      it 'tells that this is a Color, with $11 in the accumulator, and nothing in B' do
        expect(described_class.registers_after_boot(header)).to eq(
          Ruby::Gbc::Cpu::Registers.new(
            accumulator: 0x11,
            flags: 0x80,
            register_b: 0x00,
            register_c: 0x00,
            register_d: 0x00,
            register_e: 0x08,
            register_h: 0x00,
            register_l: 0x7C,
            stack_pointer: 0xFFFE,
            program_counter: 0x0100
          )
        )
      end
    end

    context 'when the game is of Nintendo' do
      let(:image) { RomImage.build(title: 'A', replaced_bytes: { 0x014B => 0x01 }) }

      it 'has the sum of the title in B' do
        expect(described_class.registers_after_boot(header)).to eq(
          Ruby::Gbc::Cpu::Registers.new(
            accumulator: 0x11,
            flags: 0x80,
            register_b: 0x41,
            register_c: 0x00,
            register_d: 0x00,
            register_e: 0x08,
            register_h: 0x00,
            register_l: 0x7C,
            stack_pointer: 0xFFFE,
            program_counter: 0x0100
          )
        )
      end
    end

    context 'when the game is of Nintendo and moves the logo by itself' do
      let(:image) { RomImage.build(title: 'C', replaced_bytes: { 0x014B => 0x01 }) }

      it 'has an address of the map in H and L too' do
        expect(described_class.registers_after_boot(header)).to eq(
          Ruby::Gbc::Cpu::Registers.new(
            accumulator: 0x11,
            flags: 0x80,
            register_b: 0x43,
            register_c: 0x00,
            register_d: 0x00,
            register_e: 0x08,
            register_h: 0x99,
            register_l: 0x1A,
            stack_pointer: 0xFFFE,
            program_counter: 0x0100
          )
        )
      end
    end
  end

  # https://gbdev.io/pandocs/Power_Up_Sequence.html#compatibility-palettes
  describe '.video_memory_after_boot' do
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(image) }

    context 'when the game does not use the logo' do
      let(:image) { RomImage.build(title: 'A', replaced_bytes: { 0x014B => 0x01 }) }

      it 'has the tiles of the logo, and not the logo on the screen' do
        expect(described_class.video_memory_after_boot(cartridge)).to eq(Ruby::Gbc::Dmg::BootLogo.tiles(cartridge.rom))
      end
    end

    context 'when the title has the sum $43' do
      let(:image) { RomImage.build(title: 'C', replaced_bytes: { 0x014B => 0x01 }) }

      it 'has the logo on the screen, as the DMG' do
        expect(described_class.video_memory_after_boot(cartridge))
          .to eq(Ruby::Gbc::Dmg::BootLogo.video_bytes(cartridge.rom))
      end
    end

    context 'when the title has the sum $58' do
      let(:image) { RomImage.build(title: 'X', replaced_bytes: { 0x014B => 0x01 }) }

      it 'has the logo on the screen, as the DMG' do
        expect(described_class.video_memory_after_boot(cartridge))
          .to eq(Ruby::Gbc::Dmg::BootLogo.video_bytes(cartridge.rom))
      end
    end
  end

  # The ROM of the header has no licensee, so its palettes are those of any game.
  describe '.picture' do
    let(:header) { Ruby::Gbc::Cartridge::Header.parse(RomImage.build) }

    context 'when nobody chooses the palettes' do
      it 'has those that the boot ROM chooses for the game', :aggregate_failures do
        picture = described_class.picture(header, nil)

        expect(picture.background_colours).to eq([0x7FFF, 0x1BEF, 0x6180, 0x0000])
        expect(picture.object_colours).to eq([0x7FFF, 0x421F, 0x1CF2, 0x0000] * 2)
      end
    end

    context 'when somebody chooses them' do
      let(:palettes) do
        Ruby::Gbc::Cgb::CompatibilityPalettes
          .new(first_objects: [1, 2, 3, 4], second_objects: [5, 6, 7, 8], background: [9, 10, 11, 12])
      end

      it 'has those', :aggregate_failures do
        picture = described_class.picture(header, palettes)

        expect(picture.background_colours).to eq([9, 10, 11, 12])
        expect(picture.object_colours).to eq([1, 2, 3, 4, 5, 6, 7, 8])
      end

      # GB_display_vblank in https://github.com/LIJI32/SameBoy/blob/master/Core/display.c
      it 'is white when the screen is off, whatever they are' do
        picture = described_class.picture(header, palettes)
        picture.complete_blank

        expect(picture.frame_buffer).to all(eq(0x7FFF))
      end
    end
  end

  # https://gbdev.io/pandocs/Power_Up_Sequence.html#compatibility-palettes
  describe '.palettes_in' do
    let(:registers) { { 0xFF69 => background, 0xFF6B => objects } }

    let(:background) { instance_double(Ruby::Gbc::Cgb::PaletteMemory) }
    let(:objects) { instance_double(Ruby::Gbc::Cgb::PaletteMemory) }

    before do
      allow(background).to receive(:palette).with(0).and_return([1, 2, 3, 4])
      allow(objects).to receive(:palette).with(0).and_return([5, 6, 7, 8])
      allow(objects).to receive(:palette).with(1).and_return([9, 10, 11, 12])
    end

    it 'has the first palette of the background, and the first two of the objects' do
      expect(described_class.palettes_in(registers))
        .to have_attributes(background: [1, 2, 3, 4], first_objects: [5, 6, 7, 8], second_objects: [9, 10, 11, 12])
    end
  end

  # Mooneye's `bits/unused_hwio-C` and `boot_hwio-C`: https://github.com/Gekkio/mooneye-test-suite/tree/main/misc
  describe '.own_registers' do
    let(:registers) { described_class.own_registers(bus:, ppu:, apu:) }

    let(:bus) { instance_double(Ruby::Gbc::Bus, select_work_ram_bank: nil) }
    let(:apu) { instance_double(Ruby::Gbc::Apu, level_of: 0) }
    let(:ppu) { instance_double(Ruby::Gbc::Ppu, video_memory:) }
    let(:video_memory) { instance_double(Ruby::Gbc::Ppu::VideoMemory, select_bank: nil) }

    # Mooneye's `boot_hwio-C` (https://github.com/Gekkio/mooneye-test-suite/blob/main/misc/boot_hwio-C.s).
    context 'when nothing was written' do
      it 'has the indexes that the boot ROM leaves', :aggregate_failures do
        expect(registers[0xFF68].read(0xFF68)).to eq(0xC8)
        expect(registers[0xFF6A].read(0xFF6A)).to eq(0xD0)
      end
    end

    # The indexes of the colours can change, but not the colours: https://github.com/LIJI32/SameBoy/blob/master/Core/memory.c
    context 'when a program writes $00 to all of them' do
      before { registers.each { |address, register| register.write(address, 0x00) } }

      it 'has 1 only in the bits with no use' do
        expect(registers.to_h { |address, register| [address, register.read(address)] })
          .to include(0xFF4F => 0xFE, 0xFF68 => 0x40, 0xFF6A => 0x40)
      end
    end

    context 'when a program writes $FF to all of them' do
      before { registers.each { |address, register| register.write(address, 0xFF) } }

      it 'has only the ones that this mode leaves' do
        expect(registers.to_h { |address, register| [address, register.read(address)] }).to eq(
          0xFF4F => 0xFE,
          0xFF68 => 0xFF,
          0xFF6A => 0xFF,
          0xFF72 => 0xFF,
          0xFF73 => 0xFF,
          0xFF75 => 0xFF,
          0xFF76 => 0x00,
          0xFF77 => 0x00
        )
      end

      it 'never changes the banks', :aggregate_failures do
        expect(video_memory).not_to have_received(:select_bank)
        expect(bus).not_to have_received(:select_work_ram_bank)
      end
    end
  end

  # The register SPD is only of CGB mode (https://gbdev.io/pandocs/CGB_Registers.html).
  describe '.speed_switch' do
    it('never has a change prepared') { expect(described_class.speed_switch).not_to be_armed }
  end

  # Its registers are only of CGB mode (https://gbdev.io/pandocs/VDMA.html).
  describe '.video_dma' do
    let(:ppu) { instance_double(Ruby::Gbc::Ppu, timing:) }
    let(:timing) { instance_double(Ruby::Gbc::Cgb::FrameTiming, :video_dma= => nil) }

    it('never has a copy to make') { expect(described_class.video_dma(ppu:)).not_to be_requested }

    it 'takes the place of the one that the timing of the picture had' do
      video_dma = described_class.video_dma(ppu:)

      expect(timing).to have_received(:video_dma=).with(video_dma)
    end
  end
end

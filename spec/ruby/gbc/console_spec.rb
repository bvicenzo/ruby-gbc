# frozen_string_literal: true

RSpec.describe Ruby::Gbc::Console do
  describe '#cpu' do
    subject(:console) { described_class.new(cartridge:) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(title: 'TETRIS')) }

    it 'starts with the registers that the boot ROM leaves, and takes no interrupts', :aggregate_failures do
      expect(console.cpu.registers).to eq(Ruby::Gbc::Dmg.registers_after_boot(cartridge.header))
      expect(console.cpu).not_to be_interrupts_enabled
    end
  end

  describe '#initialize' do
    context 'when there is no boot ROM' do
      subject(:console) { described_class.new(cartridge:, model:) }

      # Pan Docs has these registers in https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers; those that it
      # does not have, and JOYP, are in the decisions 6 to 8 of plans/25-cgb-model-and-banks.md.
      context 'and the model is the Color' do
        let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(cgb_flag: 0x80)) }
        let(:model) { Ruby::Gbc::Cgb }

        it 'starts as its boot ROM leaves it', :aggregate_failures do
          expect(console.cpu.registers).to eq(Ruby::Gbc::Cgb.registers_after_boot(cartridge.header))
          expect(console.bus.read(0xFF04)).to eq(0x1E)
          expect(console.bus.read(0xFF44)).to eq(144)
          expect([0xFF00, 0xFF02, 0xFF0F, 0xFF40, 0xFF46, 0xFF4D].map { |address| console.bus.read(address) })
            .to eq([0xFF, 0x7F, 0xE1, 0x91, 0x00, 0x7E])
        end

        # The first tile of the logo: https://gbdev.io/pandocs/Power_Up_Sequence.html
        it 'has the logo in video RAM' do
          expect(console.bus.read(0x8010)).to eq(0xF0)
        end

        it 'has two banks of video RAM' do
          console.bus.write(0x8000, 0x10)

          expect { console.bus.write(0xFF4F, 1) }.to change { console.bus.read(0x8000) }.from(0x10).to(0x00)
        end

        it 'has eight banks of work RAM' do
          console.bus.write(0xD000, 0x11)

          expect { console.bus.write(0xFF70, 7) }.to change { console.bus.read(0xD000) }.from(0x11).to(0x00)
        end

        # https://gbdev.io/pandocs/Memory_Map.html#fea0feff-range, for the revision E.
        it 'has in the addresses after OAM the high digit of their own, twice' do
          expect([0xFEA0, 0xFEAF, 0xFEB0, 0xFEFF].map { |address| console.bus.read(address) })
            .to eq([0xAA, 0xAA, 0xBB, 0xFF])
        end
      end

      context 'and the model is the Color with a game of the original' do
        let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }
        let(:model) { Ruby::Gbc::Cgb::NonCgbMode }

        it 'starts as its boot ROM leaves it, with no registers of the Color', :aggregate_failures do
          expect(console.cpu.registers).to eq(Ruby::Gbc::Cgb::NonCgbMode.registers_after_boot(cartridge.header))
          expect(console.bus.read(0xFF04)).to eq(0x26)
          expect([0xFF00, 0xFF02, 0xFF4D, 0xFF4F, 0xFF70].map { |address| console.bus.read(address) })
            .to eq([0xFF, 0x7E, 0xFF, 0xFE, 0xFF])
        end
      end
    end

    # The console is turned on, and what a boot ROM would do is written straight to the bus. No document says what the
    # registers have before it (plans/33-optional-boot-roms.md, decision 6).
    context 'when there is a boot ROM' do
      context 'and the model is the original' do
        subject(:console) { described_class.new(cartridge:, boot_rom:) }

        let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(replaced_bytes: { 0 => 0xCA })) }
        # LD A, 1; NOP until the end, where LDH ($50), A
        let(:boot_rom) { [0x3E, 0x01, *Array.new(252, 0x00), 0xE0, 0x50] }

        it 'starts at the address 0 of the boot ROM', :aggregate_failures do
          expect(console.cpu.registers).to eq(Ruby::Gbc::Cpu::Registers.new)
          expect(console.bus.read(0x0000)).to eq(0x3E)
          expect(console.bus.read(0xFF50)).to eq(0xFE)
        end

        it 'has the LCD and the sound off, and nothing in video RAM', :aggregate_failures do
          expect([0xFF26, 0xFF40, 0xFF44, 0xFF47, 0x8010].map { |address| console.bus.read(address) })
            .to eq([0x70, 0x00, 0x00, 0x00, 0x00])
          expect([0xFF00, 0xFF04, 0xFF0F].map { |address| console.bus.read(address) }).to eq([0xCF, 0x00, 0xE0])
        end

        it 'has already what no boot ROM writes: the palettes of the objects and the page of the OAM DMA' do
          expect([0xFF46, 0xFF48, 0xFF49].map { |address| console.bus.read(address) }).to eq([0xFF, 0xFF, 0xFF])
        end

        it 'goes on in the cartridge when the boot ROM unmaps itself', :aggregate_failures do
          254.times { console.step }

          expect(console.cpu.registers).to have_attributes(program_counter: 0x0100, accumulator: 0x01)
          expect(console.bus.read(0x0000)).to eq(0xCA)
          expect(console.bus.read(0xFF50)).to eq(0xFF)
        end
      end

      context 'and the model is the Color' do
        subject(:console) { described_class.new(cartridge:, model: Ruby::Gbc::Cgb, boot_rom: Array.new(0x900, 0x00)) }

        let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(cgb_flag: 0x80)) }

        before do
          console.bus.write(0xFF4C, 0x80)
          console.bus.write(0xFF70, 0x03)
          console.bus.write(0xFF50, 0x11)
        end

        it 'keeps its registers, but for the one that chose the mode', :aggregate_failures do
          expect(console.bus.read(0xFF4C)).to eq(0xFF)
          expect([0xFF02, 0xFF4D, 0xFF70].map { |address| console.bus.read(address) }).to eq([0x7F, 0x7E, 0xFB])
        end
      end

      context 'and the model is the Color with a game of the original' do
        subject(:console) do
          described_class
            .new(cartridge:, model: Ruby::Gbc::Cgb::NonCgbMode, boot_rom: Array.new(0x900, 0x00), colours:)
        end

        let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

        # The first colour of the background is 1, and then the index of the byte is 2.
        before do
          console.bus.write(0xFF68, 0x80)
          console.bus.write(0xFF69, 0x01)
          console.bus.write(0xFF69, 0x00)
          console.bus.write(0xFF72, 0x5A)
          console.bus.write(0x8010, 0xAB)
          console.bus.write(0xFF40, 0x91)
        end

        context 'and the boot ROM did not unmap itself yet' do
          let(:colours) { nil }

          it 'has the registers of the Color' do
            expect([0xFF4D, 0xFF4F, 0xFF70].map { |address| console.bus.read(address) }).to eq([0x7E, 0xFE, 0xF8])
          end
        end

        # No boot ROM that we know does it. The copy is out of reach in the other mode, so nobody would make it.
        context 'and the boot ROM left an HDMA that did not end' do
          let(:colours) { nil }

          before do
            console.bus.write(0xFF55, 0x85)
            console.bus.write(0xFF4C, 0x04)
            console.bus.write(0xFF50, 0x11)
          end

          it 'waits for no copy' do
            2.times { console.run_frame }

            expect(console.interrupts.next_deadline).to be > console.bus.elapsed_dots
          end
        end

        context 'and the boot ROM chose the compatibility mode' do
          before do
            console.bus.write(0xFF4C, 0x04)
            console.bus.write(0xFF50, 0x11)
          end

          context 'and nobody chose the colours' do
            let(:colours) { nil }

            it 'has the registers of the Color no more' do
              addresses = [0xFF02, 0xFF4C, 0xFF4D, 0xFF51, 0xFF69, 0xFF70, 0xFF74]

              expect(addresses.map { |address| console.bus.read(address) }).to eq([0x7E, *([0xFF] * 6)])
            end

            it 'keeps the memory, and what the registers of both modes had' do
              expect([0xFF68, 0xFF72, 0x8010].map { |address| console.bus.read(address) }).to eq([0xC2, 0x5A, 0xAB])
            end

            it 'shows the game in the colours that the boot ROM left' do
              2.times { console.run_frame }

              expect(console.frame_buffer).to all(eq(0x0001))
            end
          end

          context 'but somebody chose the colours' do
            let(:colours) do
              Ruby::Gbc::Cgb::CompatibilityPalettes
                .new(background: [2, 3, 4, 5], first_objects: [6] * 4, second_objects: [7] * 4)
            end

            it 'shows the game in those' do
              2.times { console.run_frame }

              expect(console.frame_buffer).to all(eq(2))
            end
          end
        end
      end

      # SameBoy's own, built as the README says and copied to roms/. They leave the documented state, but for what depends
      # on how long they take: DIV, STAT and LY (docs/architecture.md, Boot and revisions).
      context 'and it is a real one, which runs to its end', :slow do
        context 'and it is that of the DMG', local_rom: 'dmg_boot.bin' do
          subject(:comparison) { BootComparison.new(cartridge:, model: Ruby::Gbc::Dmg, boot_rom_path:) }

          let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(title: 'TETRIS')) }
          let(:boot_rom_path) { local_rom_path('dmg_boot.bin') }

          it 'leaves the state that the console starts from without it', :aggregate_failures do
            expect(comparison.cpu_registers.uniq).to be_one
            expect(comparison.differences).to be_empty
          end
        end

        context 'and it is that of the Color, with a game of the original', local_rom: 'cgb_boot.bin' do
          subject(:comparison) { BootComparison.new(cartridge:, model: Ruby::Gbc::Cgb::NonCgbMode, boot_rom_path:) }

          let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(title: 'TETRIS')) }
          let(:boot_rom_path) { local_rom_path('cgb_boot.bin') }

          it 'leaves the state that the console starts from without it', :aggregate_failures do
            expect(comparison.cpu_registers.uniq).to be_one
            expect(comparison.differences).to be_empty
          end
        end

        context 'and it is that of the Color, with a game made for it', local_rom: 'cgb_boot.bin' do
          subject(:comparison) { BootComparison.new(cartridge:, model: Ruby::Gbc::Cgb, boot_rom_path:) }

          let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(cgb_flag: 0x80)) }
          let(:boot_rom_path) { local_rom_path('cgb_boot.bin') }

          # The index of the palettes is another, which no document gives in CGB Mode.
          it 'leaves the state that the console starts from without it', :aggregate_failures do
            expect(comparison.cpu_registers.uniq).to be_one
            expect(comparison.differences).to eq([0xFF68])
          end
        end
      end
    end
  end

  # https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers
  describe '#bus' do
    subject(:console) { described_class.new(cartridge:) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(replaced_bytes: { 0x0150 => 0x31 })) }

    it('reaches the cartridge') { expect(console.bus.read(0x0150)).to eq(0x31) }

    # https://github.com/Gekkio/mooneye-test-suite/blob/main/acceptance/boot_div-dmgABCmgb.s
    it 'reaches the system counter, which the boot ROM left running' do
      expect(console.bus.read(0xFF04)).to eq(0xAB)
    end

    it 'reaches the timer', :aggregate_failures do
      expect(console.bus.read(0xFF05)).to eq(0x00)
      expect(console.bus.read(0xFF06)).to eq(0x00)
      expect(console.bus.read(0xFF07)).to eq(0xF8)
    end

    # The bit that the slowest rate watches is on: $ABCC has the bit 9 on.
    it 'tells the timer when DIV is written' do
      console.bus.write(0xFF07, 0b100)

      expect { console.bus.write(0xFF04, 0) }.to change { console.bus.peek(0xFF05) }.from(0).to(1)
    end

    it 'reaches the serial port', :aggregate_failures do
      expect(console.bus.read(0xFF01)).to eq(0x00)
      expect(console.bus.read(0xFF02)).to eq(0x7E)
    end

    # A bit takes two falling edges of the bit 7 of the system counter, every 256 dots. That bit is on when DIV is
    # written, so the first of the 16 edges is at the write, and the others count from it.
    it 'tells the serial port when DIV is written', :aggregate_failures do
      console.bus.write(0xFF02, 0x81)
      console.bus.write(0xFF04, 0)
      console.bus.idle_until(8 + (15 * 256) - 8)

      expect(console.bus.read(0xFF02)).to eq(0xFF)
      expect(console.bus.read(0xFF02)).to eq(0x7F)
    end

    # In the middle of an instruction, the devices may be behind the clock when IF is read.
    it 'has in IF the interrupt that the timer has just requested' do
      console.bus.write(0xFF05, 0xFF)
      console.bus.write(0xFF07, 0b101)
      console.bus.idle_until(100)

      expect(console.bus.read(0xFF0F)).to eq(0xE5)
    end

    it 'has in IF the interrupt that the serial port has just requested' do
      console.bus.write(0xFF02, 0x81)
      console.bus.idle_until(5000)

      expect(console.bus.read(0xFF0F)).to eq(0xE9)
    end

    it 'reaches the joypad, with both groups of buttons selected' do
      expect(console.bus.read(0xFF00)).to eq(0xCF)
    end

    # The boot ROM leaves the LCD on: https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers
    it 'reaches the PPU, in the VBlank where the boot ROM left it', :aggregate_failures do
      expect(console.bus.read(0xFF40)).to eq(0x91)
      expect(console.bus.read(0xFF41)).to eq(0x85)
      expect(console.bus.read(0xFF44)).to eq(0x00)
      expect(console.bus.read(0xFF47)).to eq(0xFC)
    end

    # The boot ROM leaves the first channel on: https://gbdev.io/pandocs/Power_Up_Sequence.html#hardware-registers
    it 'reaches the sound, as the boot ROM left it' do
      expect([*0xFF10..0xFF14, 0xFF24, 0xFF25, 0xFF26].map { |address| console.bus.read(address) })
        .to eq([0x80, 0xBF, 0xF3, 0xFF, 0xBF, 0x77, 0xF3, 0xF1])
    end

    it 'reaches the wave of the sound' do
      expect { console.bus.write(0xFF3F, 0xAB) }.to change { console.bus.read(0xFF3F) }.to(0xAB)
    end

    # The bit 4 of DIV is on when it is written, and the note has one tick left:
    # https://gbdev.io/pandocs/Audio_details.html#div-apu
    it 'tells the sound when DIV is written' do
      console.bus.write(0xFF26, 0x00)
      console.bus.write(0xFF04, 0)
      console.bus.write(0xFF26, 0x80)
      [[0xFF11, 0x3F], [0xFF12, 0xF0], [0xFF14, 0xC0]].each { |address, value| console.bus.write(address, value) }
      console.bus.idle_until(console.bus.elapsed_dots + 4096)

      expect { console.bus.write(0xFF04, 0) }.to change { console.bus.read(0xFF26) }.from(0xF1).to(0xF0)
    end

    # https://gbdev.gg8.se/wiki/articles/Gameboy_Bootstrap_ROM
    it 'finds in video RAM the logo that the boot ROM left there', :aggregate_failures do
      expect(console.bus.read(0x8010)).to eq(0b1111_0000)
      expect(console.bus.read(0x9904)).to eq(1)
    end

    it 'reaches the memories of the PPU', :aggregate_failures do
      console.bus.write(0x8000, 0x12)
      console.bus.write(0xFE00, 0x34)

      expect(console.bus.read(0x8000)).to eq(0x12)
      expect(console.bus.read(0xFE00)).to eq(0x34)
    end

    it 'reaches the interrupts, where VBlank is already requested', :aggregate_failures do
      expect(console.bus.read(0xFF0F)).to eq(0xE1)
      expect(console.bus.read(0xFFFF)).to eq(0x00)
    end
  end

  describe '#step' do
    subject(:console) { described_class.new(cartridge:, model:) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(image) }

    context 'when no device has anything to do' do
      let(:model) { Ruby::Gbc::Dmg }
      let(:image) { RomImage.build }

      it 'runs one instruction', :aggregate_failures do
        expect { console.step }.to change { console.cpu.registers.program_counter }.by(1)
        expect(console.bus.elapsed_dots).to eq(4)
      end

      it 'does not spend time on the devices' do
        allow(console.interrupts).to receive(:catch_up_devices)
        console.step

        expect(console.interrupts).not_to have_received(:catch_up_devices)
      end
    end

    # LD A, 1; LDH ($51), A; XOR A; LDH ($40), A; LDH ($55), A. After the jump over the header, where the source is too.
    context 'when a program asks for a copy to video RAM' do
      let(:model) { Ruby::Gbc::Cgb }
      let(:image) do
        RomImage.with_program([[0x3E, 0x01], [0xE0, 0x51], [0xAF], [0xE0, 0x40], [0xE0, 0x55]], cgb_flag: 0xC0)
      end

      before { 5.times { console.step } }

      # The instruction takes 12 dots, the read of the next opcode 4 and the copy 32.
      it 'makes it right after that instruction, and the CPU waits', :aggregate_failures do
        expect { console.step }.to change { console.bus.elapsed_dots }.by(12 + 4 + 32)
        expect((0x8000..0x8002).map { |address| console.bus.peek(address) }).to eq([0xC3, 0x50, 0x01])
      end
    end

    # LD A, 5; LDH ($07), A; STOP; LDH A, ($04). After the jump over the header.
    context 'when the console is stopped, and a button is pressed' do
      let(:model) { Ruby::Gbc::Dmg }
      let(:image) { RomImage.with_program([[0x3E, 0x05], [0xE0, 0x07], [0x10, 0x00], [0xF0, 0x04]], length: 4) }

      before { 1000.times { console.step } }

      it 'keeps the timer as it was until then' do
        expect { 1000.times { console.step } }.not_to(change { console.bus.peek(0xFF05) })
      end

      it 'runs the next instruction, with DIV still 0', :aggregate_failures do
        console.buttons = Ruby::Gbc::Joypad::START
        console.step

        expect(console.cpu).to be_running
        expect(console.cpu.registers.accumulator).to eq(0)
      end
    end

    # The CPU looks at the interrupts at the end of the machine cycle that fetches the next instruction: it gives that
    # instruction up, and the cycle is already the first of the 5 of the call. Gambatte's ROMs `tima/tc00_late_tc01`
    # judge it: https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test
    context 'when the timer requests its interrupt while the next instruction is fetched' do
      # EI; then only NOP, from $0151 on.
      let(:model) { Ruby::Gbc::Dmg }
      let(:image) { RomImage.with_program([[0xFB]], length: 1) }

      # The timer overflows 16 dots after the write to DIV, and 8 after the last of these writes. The interrupt comes 4
      # dots later, when two instructions have run and the third is being fetched.
      before do
        2.times { console.step }
        console.bus.write(0xFF0F, 0x00)
        console.bus.write(0xFFFF, 0x04)
        console.bus.write(0xFF04, 0x00)
        console.bus.write(0xFF05, 0xFF)
        console.bus.write(0xFF07, 0b101)
        2.times { console.step }
      end

      it 'calls the handler in place of that instruction', :aggregate_failures do
        expect { console.step }.to change(console.bus, :elapsed_dots).by(20)
        expect(console.cpu.registers).to have_attributes(program_counter: 0x0050, stack_pointer: 0xFFFC)
      end
    end

    # GBMicrotest's `int_timer_halt` and `int_timer_nops` measure one machine cycle between this case and the one above:
    # https://github.com/aappleby/GBMicrotest
    context 'when the timer requests its interrupt while the CPU is halted' do
      # EI; HALT
      let(:model) { Ruby::Gbc::Dmg }
      let(:image) { RomImage.with_program([[0xFB], [0x76]], length: 2) }

      before do
        2.times { console.step }
        console.bus.write(0xFF0F, 0x00)
        console.bus.write(0xFFFF, 0x04)
        console.bus.write(0xFF04, 0x00)
        console.bus.write(0xFF05, 0xFF)
        console.bus.write(0xFF07, 0b101)
        2.times { console.step }
      end

      it 'lets that machine cycle end, and only then calls the handler', :aggregate_failures do
        expect { console.step }.to change(console.bus, :elapsed_dots).by(4)
        expect { console.step }.to change(console.bus, :elapsed_dots).by(20)
        expect(console.cpu.registers.program_counter).to eq(0x0050)
      end
    end

    # When a CPU in HALT looks at the interrupts (docs/architecture.md, Clock model). GBMicrotest's `int_*_halt` judge it
    # on the DMG, and Gambatte's `halt` on the Color.
    context 'when a device has something to do while the CPU of the DMG is halted' do
      let(:model) { Ruby::Gbc::Dmg }
      let(:image) { RomImage.with_program([[0x76]], length: 1) }

      before do
        console.step
        allow(console.interrupts).to receive_messages(next_deadline: 0, catch_up_devices: nil)
      end

      it 'asks it in the middle of the machine cycle' do
        console.step

        expect(console.interrupts).to have_received(:catch_up_devices).with(console.bus.elapsed_dots + 2)
      end
    end

    context 'when a device has something to do while the CPU of the Color is halted' do
      let(:model) { Ruby::Gbc::Cgb }
      let(:image) { RomImage.with_program([[0x76]], length: 1) }

      before do
        console.step
        allow(console.interrupts).to receive_messages(next_deadline: 0, catch_up_devices: nil)
      end

      it 'asks it at the end of the machine cycle' do
        console.step

        expect(console.interrupts).to have_received(:catch_up_devices).with(console.bus.elapsed_dots)
      end
    end

    # LD A, 1; LDH ($4D), A; STOP; INC B. Without interrupts the pause ends by itself
    # (https://gbdev.io/pandocs/Reducing_Power_Consumption.html, the chart).
    context 'when a program of the Color doubles the speed' do
      let(:model) { Ruby::Gbc::Cgb }
      let(:image) do
        RomImage.with_program([[0x3E, 0x01], [0xE0, 0x4D], [0x10, 0x00], [0x04]], length: 4, cgb_flag: 0x80)
      end

      before do
        console.bus.write(0xFFFF, 0x00)
        console.step until console.bus.peek(0xFF4D).allbits?(0x80)
      end

      it 'rests for 32 768 machine cycles of 2 dots, and goes on with the next instruction', :aggregate_failures do
        expect { console.step until console.cpu.running? }.to change(console.bus, :elapsed_dots).by(65_536 + 2)
        expect(console.cpu.registers.register_b).to eq(1)
      end

      it 'runs an instruction in half of the dots after it' do
        console.step until console.cpu.running?

        expect { console.step }.to change(console.bus, :elapsed_dots).by(2)
      end
    end

    context 'when a serial transfer ends during the instruction' do
      let(:model) { Ruby::Gbc::Dmg }
      let(:image) { RomImage.build }

      before do
        console.bus.write(0xFFFF, 0x08)
        console.bus.write(0xFF02, 0x81)
        console.bus.idle_until(console.bus.elapsed_dots + 4092)
      end

      it 'requests its interrupt' do
        console.step

        expect(console.bus.read(0xFF0F)).to eq(0xE9)
      end
    end
  end

  # The program does nothing, so the screen is what the boot ROM left: a black logo on white. Its first tile is in the
  # column 32 of the line 64, and has 4 black pixels there.
  describe '#frame_buffer' do
    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

    context 'when nobody chooses the shades' do
      subject(:console) { described_class.new(cartridge:) }

      it 'has the white and the black of a neutral grey scale, in 15 bits', :aggregate_failures do
        console.run_frame

        expect(console.frame_buffer.size).to eq(160 * 144)
        expect(console.frame_buffer[(64 * 160) + 31, 6]).to eq([0x7FFF, 0, 0, 0, 0, 0x7FFF])
      end
    end

    context 'when somebody chooses the shades' do
      subject(:console) { described_class.new(cartridge:, colours: [4, 3, 2, 1]) }

      it 'has those' do
        console.run_frame

        expect(console.frame_buffer[(64 * 160) + 31, 6]).to eq([4, 1, 1, 1, 1, 4])
      end
    end
  end

  describe '#samples' do
    subject(:console) { described_class.new(cartridge: Ruby::Gbc::Cartridge::Loader.from_bytes(image)) }

    # JR -2, an instruction that jumps to itself.
    context 'when a program does nothing' do
      let(:image) { RomImage.with_program([[0x18, 0xFE]]) }

      # A frame has 70 224 dots of the 4 194 304 in a second, so 803.65 samples.
      it 'has the time of each frame, with a left and a right for each sample' do
        sizes = Array.new(20) { console.run_frame && console.samples.size }

        expect(sizes.last(19).uniq).to contain_exactly(2 * 803, 2 * 804)
      end

      it 'is silent, because the note of the boot ROM has faded' do
        console.run_frame

        expect(console.samples.each_slice(2).uniq.size).to eq(1)
      end
    end

    # LD A, value; LDH (register), A for the volume and the period of the second channel, and then JR -2. The period
    # $700 is 131 072 / (2048 - 1792) = 512 Hz
    # (https://gbdev.io/pandocs/Audio_Registers.html#ff13--aud1low-channel-1-period-low-write-only), and 60 frames are
    # 1.0046 seconds.
    context 'when a program plays a note' do
      let(:image) { RomImage.with_program([[0x3E, 0xF0], [0xE0, 0x17], [0x3E, 0x87], [0xE0, 0x19], [0x18, 0xFE]]) }

      it 'goes up and down as many times a second as the period says' do
        levels = Array.new(60) { console.run_frame && console.samples.each_slice(2).map(&:first) }.flatten
        middle = levels.minmax.sum / 2
        waves = levels.each_cons(2).count { |before, after| before < middle && after >= middle }

        expect(waves).to be_within(1).of(514)
      end
    end
  end

  describe '#buttons=' do
    context 'when a program reads the joypad' do
      subject(:console) { described_class.new(cartridge: Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build)) }

      it 'holds those buttons down from now on' do
        expect { console.buttons = Ruby::Gbc::Joypad::RIGHT | Ruby::Gbc::Joypad::START }
          .to change { console.bus.peek(0xFF00) }.from(0xCF).to(0xC6)
      end
    end

    # LDH A, ($00); LDH ($47), A; JR -6: the buttons are the palette of the picture.
    context 'when two consoles get the buttons of the same script' do
      subject(:consoles) { Array.new(2) { described_class.new(cartridge:, colours: [0, 1, 2, 3]) } }

      let(:cartridge) do
        image = RomImage.with_program([[0xF0, 0x00], [0xE0, 0x47], [0x18, 0xFA]], length: 3)

        Ruby::Gbc::Cartridge::Loader.from_bytes(image)
      end
      let(:script) { Ruby::Gbc::Joypad::Script.parse('[{ frame: 2, held: [b] }, { frame: 4, held: [] }]') }

      it 'has the same pictures in both, and those that the buttons make', :aggregate_failures do
        first, second = consoles.map do |console|
          Array.new(6) do |frame|
            console.buttons = script.buttons_at(frame)
            console.run_frame
            console.frame_buffer.dup
          end
        end

        expect(first).to eq(second)
        expect(first.map(&:last)).to eq([3, 3, 1, 1, 3, 3])
      end
    end
  end

  # A frame has 70 224 dots, and VBlank starts at the line 144: https://gbdev.io/pandocs/Rendering.html
  describe '#run_frame' do
    subject(:console) { described_class.new(cartridge:) }

    let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(image) }

    context 'when the CPU runs all the time' do
      # JR -2, an instruction of 12 dots that jumps to itself.
      let(:image) { RomImage.build(replaced_bytes: { 0x0100 => 0x18, 0x0101 => 0xFE }) }

      it 'runs until VBlank starts, and to the end of its last instruction', :aggregate_failures do
        console.run_frame

        expect(console.bus.peek(0xFF44)).to eq(144)
        expect(console.bus.peek(0xFF0F)).to eq(0xE1)
      end

      it 'does not add up what each frame had in excess' do
        console.run_frame

        expect { 3.times { console.run_frame } }
          .to change(console.bus, :elapsed_dots).by(be_between((3 * 70_224) - 11, (3 * 70_224) + 11))
      end
    end

    context 'when the CPU halts, and nothing will wake it up' do
      let(:image) { RomImage.build(replaced_bytes: { 0x0100 => 0x76 }) }

      it 'ends all the same, with the CPU at rest', :aggregate_failures do
        console.run_frame

        expect { console.run_frame }.to change(console.bus, :elapsed_dots).by(70_224)
        expect(console.cpu).to be_halted
      end
    end

    context 'when an undefined opcode locks the CPU up' do
      let(:image) { RomImage.build(replaced_bytes: { 0x0100 => 0xD3 }) }

      it 'ends all the same' do
        console.run_frame

        expect { console.run_frame }.to change(console.bus, :elapsed_dots).by(70_224)
      end
    end

    # LD A, 5; LDH ($07), A; LD A, $81; LDH ($02), A; STOP; INC B; JR -2. The timer goes up every 16 dots, and a
    # transfer of the serial port runs. Both watch the counter behind DIV, which goes back to 0 with STOP, and stays
    # there (https://gbdev.io/pandocs/Timer_and_Divider_Registers.html#ff04--div-divider-register).
    context 'when the console stops until a button is pressed' do
      let(:image) do
        RomImage.with_program(
          [[0x3E, 0x05], [0xE0, 0x07], [0x3E, 0x81], [0xE0, 0x02], [0x10, 0x00], [0x04], [0x18, 0xFE]],
          length: 7
        )
      end

      before { 2.times { console.run_frame } }

      it 'has frames all the same, of the usual length' do
        expect { 3.times { console.run_frame } }.to change(console.bus, :elapsed_dots).by(3 * 70_224)
      end

      it 'keeps DIV, the timer and the serial port as they were', :aggregate_failures do
        expect { console.run_frame }.not_to(change { [0xFF01, 0xFF02, 0xFF05].map { console.bus.peek(it) } })
        expect(console.cpu).to be_stopped
        expect(console.bus.peek(0xFF04)).to eq(0)
        expect(console.bus.peek(0xFF0F)).to eq(0xE1)
      end

      it 'goes on in the frame in which one is held, and the devices too', :aggregate_failures do
        console.buttons = Ruby::Gbc::Joypad::START
        console.run_frame

        expect(console.cpu.registers.register_b).to eq(1)
        expect(console.bus.peek(0xFF02)).to eq(0x7F)
        expect(console.bus.peek(0xFF0F)).to eq(0xFD)
      end
    end

    # LD A, $11; LDH ($40), A; HALT
    context 'when the program turns the LCD off, and there is no VBlank' do
      let(:image) { RomImage.with_program([[0x3E, 0x11], [0xE0, 0x40], [0x76]], length: 3) }

      it 'ends when the time of a frame has passed' do
        2.times { console.run_frame }

        expect { console.run_frame }.to change(console.bus, :elapsed_dots).by(70_224)
      end
    end

    # LD A, $04; LDH ($FF), A; LD A, $05; LDH ($07), A; HALT; INC B; HALT
    context 'when the CPU halts until the timer overflows' do
      let(:image) do
        RomImage.with_program(
          [[0x3E, 0x04], [0xE0, 0xFF], [0x3E, 0x05], [0xE0, 0x07], [0x76], [0x04], [0x76]],
          length: 7
        )
      end

      it 'wakes up, and runs the instruction after HALT' do
        console.run_frame

        expect(console.cpu.registers.register_b).to eq(1)
      end
    end

    # LD A, $08; LDH ($FF), A; LD A, $81; LDH ($02), A; HALT; INC B; HALT
    context 'when the CPU halts until the end of a serial transfer' do
      let(:image) do
        RomImage.with_program(
          [[0x3E, 0x08], [0xE0, 0xFF], [0x3E, 0x81], [0xE0, 0x02], [0x76], [0x04], [0x76]],
          length: 7
        )
      end

      it 'wakes up, and runs the instruction after HALT' do
        console.run_frame

        expect(console.cpu.registers.register_b).to eq(1)
      end
    end

    # LD A, $85; LDH ($55), A; and an undefined opcode, on the Color.
    context 'when the CPU locks up while the DMA to video RAM has blocks to copy' do
      let(:image) { RomImage.with_program([[0x3E, 0x85], [0xE0, 0x55], [0xD3]], cgb_flag: 0x80) }

      it 'still ends the frame, with no block copied' do
        game = Ruby::Gbc::Cartridge::Loader.from_bytes(image)
        console_of_the_color = described_class.new(cartridge: game, model: Ruby::Gbc::Cgb)
        console_of_the_color.run_frame

        expect(console_of_the_color.bus.peek(0xFF55)).to eq(0x05)
      end
    end
  end

  describe '#real_time_clock' do
    subject(:console) { described_class.new(cartridge: Ruby::Gbc::Cartridge::Loader.from_bytes(image)) }

    context 'when the cartridge has no clock' do
      let(:image) { RomImage.build }

      it { expect(console.real_time_clock).to be_nil }
    end

    context 'when the cartridge has a clock' do
      context 'and the CPU goes at its normal speed' do
        # JR to itself.
        let(:image) { RomImage.with_program([[0x18, 0xFE]], type: 0x0F) }

        it 'goes with the time of the game' do
          60.times { console.run_frame }

          expect(console.real_time_clock.registers).to eq([1, 0, 0, 0, 0])
        end
      end

      context 'and the CPU goes at double speed' do
        # XOR A; LDH ($FF), A; LD A, 1; LDH ($4D), A; STOP; JR to itself.
        let(:image) do
          program = [[0xAF], [0xE0, 0xFF], [0x3E, 0x01], [0xE0, 0x4D], [0x10, 0x00], [0x18, 0xFE]]

          RomImage.with_program(program, type: 0x0F, cgb_flag: 0x80)
        end

        it 'goes with the time of the game, and no faster' do
          color = described_class.new(cartridge: Ruby::Gbc::Cartridge::Loader.from_bytes(image), model: Ruby::Gbc::Cgb)
          60.times { color.run_frame }

          expect(color.real_time_clock.registers).to eq([1, 0, 0, 0, 0])
        end
      end
    end
  end

  describe '#battery_ram' do
    context 'when the cartridge has no battery' do
      subject(:console) { described_class.new(cartridge: Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build)) }

      it { expect(console.battery_ram).to be_nil }
    end

    context 'when the cartridge has a battery' do
      subject(:console) { described_class.new(cartridge:) }

      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build(type: 0x03, ram_size: 0x02)) }

      it 'is what the battery keeps' do
        expect { console.battery_ram = Array.new(8192, 5) }
          .to change(console, :battery_ram).from(Array.new(8192, 0)).to(Array.new(8192, 5))
      end
    end
  end

  describe '#booting?' do
    context 'when there is no boot ROM' do
      subject(:console) { described_class.new(cartridge: Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build)) }

      it { is_expected.not_to be_booting }
    end

    context 'when there is a boot ROM' do
      subject(:console) { described_class.new(cartridge:, boot_rom: Array.new(0x100, 0x00)) }

      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }

      it 'is so until the boot ROM unmaps itself' do
        expect { console.bus.write(0xFF50, 0x01) }.to change(console, :booting?).from(true).to(false)
      end
    end
  end

  describe '#restore' do
    context 'when a game goes back' do
      subject(:console) { described_class.new(cartridge:) }

      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.counting_in_its_ram) }

      it 'has the memories, the registers and the time of then', :aggregate_failures do
        console.run_frame
        snapshot = console.snapshot
        moment = [console.battery_ram, console.cpu.registers, console.bus.elapsed_dots]
        console.battery_ram = Array.new(8192, 0xAA)
        console.run_frame
        console.restore(snapshot)

        expect([console.battery_ram, console.cpu.registers, console.bus.elapsed_dots]).to eq(moment)
        expect(console.bus.read(0x0100)).to eq(0xC3)
      end
    end

    context 'when the console still runs its boot ROM' do
      subject(:console) { described_class.new(cartridge:, model:, boot_rom: Array.new(0x900, 0x00)) }

      let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build) }
      let(:model) { Ruby::Gbc::Cgb::NonCgbMode }

      it 'goes to the game, in its mode', :aggregate_failures do
        console.restore(described_class.new(cartridge:, model:).snapshot)

        expect(console).not_to be_booting
        expect(console.cpu.registers.program_counter).to eq(0x0100)
        expect([0xFF50, 0xFF4D].map { |address| console.bus.read(address) }).to eq([0xFF, 0xFF])
      end
    end

    context 'when the bytes are not a snapshot' do
      subject(:console) { described_class.new(cartridge: Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build)) }

      it 'raises an error, and changes nothing', :aggregate_failures do
        cpu = console.cpu

        expect { console.restore('nothing that Marshal wrote') }.to raise_error(TypeError)
        expect(console.cpu).to be(cpu)
      end
    end

    # A state is the same whichever console it goes to, so these go to a new one.
    context 'when a whole game goes on from there', :slow do
      context 'and the model is the original', test_rom: 'scribbltests/fairylake/fairylake.gb' do
        subject(:console) { described_class.new(cartridge:, model: Ruby::Gbc::Dmg) }

        let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_file(test_rom_path('scribbltests/fairylake/fairylake.gb')) }

        it 'goes on as if nobody had stopped it' do
          PlayedFrames.digests(console, 400)
          snapshot = console.snapshot
          restored = described_class.new(cartridge:, model: Ruby::Gbc::Dmg)
          restored.restore(snapshot)

          expect(PlayedFrames.digests(restored, 600)).to eq(PlayedFrames.digests(console, 600))
        end
      end

      context 'and the model is the Color in Non-CGB mode', test_rom: 'scribbltests/fairylake/fairylake.gb' do
        subject(:console) { described_class.new(cartridge:, model: Ruby::Gbc::Cgb::NonCgbMode) }

        let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_file(test_rom_path('scribbltests/fairylake/fairylake.gb')) }

        it 'goes on as if nobody had stopped it' do
          PlayedFrames.digests(console, 400)
          snapshot = console.snapshot
          restored = described_class.new(cartridge:, model: Ruby::Gbc::Cgb::NonCgbMode)
          restored.restore(snapshot)

          expect(PlayedFrames.digests(restored, 600)).to eq(PlayedFrames.digests(console, 600))
        end
      end

      context 'and the model is the Color', test_rom: 'scribbltests/fairylake/fairylake.gb' do
        subject(:console) { described_class.new(cartridge:, model: Ruby::Gbc::Cgb) }

        let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_file(test_rom_path('scribbltests/fairylake/fairylake.gb')) }

        it 'goes on as if nobody had stopped it' do
          PlayedFrames.digests(console, 400)
          snapshot = console.snapshot
          restored = described_class.new(cartridge:, model: Ruby::Gbc::Cgb)
          restored.restore(snapshot)

          expect(PlayedFrames.digests(restored, 600)).to eq(PlayedFrames.digests(console, 600))
        end
      end

      context 'and the game is made for the Color, and has a clock', local_rom: 'pokemon-crystal.gbc' do
        subject(:console) { described_class.new(cartridge:, model: Ruby::Gbc::Cgb) }

        let(:cartridge) { Ruby::Gbc::Cartridge::Loader.from_file(local_rom_path('pokemon-crystal.gbc')) }

        it 'goes on as if nobody had stopped it' do
          PlayedFrames.digests(console, 400)
          snapshot = console.snapshot
          restored = described_class.new(cartridge:, model: Ruby::Gbc::Cgb)
          restored.restore(snapshot)

          expect(PlayedFrames.digests(restored, 600)).to eq(PlayedFrames.digests(console, 600))
        end
      end
    end
  end
end

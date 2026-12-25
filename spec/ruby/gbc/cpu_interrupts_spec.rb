# frozen_string_literal: true

# What the CPU does when an interrupt is pending, which means requested and enabled:
# https://gbdev.io/pandocs/Interrupts.html and https://gbdev.io/pandocs/halt.html
#
# The interrupts are written to the controller itself, and not through the bus, which in most examples is a plain memory.
RSpec.describe Ruby::Gbc::Cpu do
  describe '#step' do
    let(:interrupts) { Ruby::Gbc::InterruptController.new }

    context 'when an interrupt is pending, but the CPU does not take interrupts' do
      subject(:cpu) { described_class.new(bus: FlatBus.new({}), interrupts:, interrupts_enabled: false) }

      before do
        interrupts.write(0xFFFF, 0b0_0100)
        interrupts.write(0xFF0F, 0b0_0100)
      end

      it 'runs the next instruction, and leaves the request there', :aggregate_failures do
        cpu.step

        expect(cpu.registers.program_counter).to eq(0x0001)
        expect(interrupts.pending).to eq(0b0_0100)
      end
    end

    # The two pushes are the last of the 5 machine cycles: plans/06-interrupts-halt-and-serial.md, decision 3.
    context 'when an interrupt is pending, and the CPU takes interrupts' do
      subject(:cpu) { described_class.new(bus:, interrupts:, registers:, interrupts_enabled: true) }

      let(:bus) { FlatBus.new({}) }
      let(:registers) { described_class::Registers.new(program_counter: 0xC123, stack_pointer: 0xD000) }

      before do
        interrupts.write(0xFFFF, 0b0_0110)
        interrupts.write(0xFF0F, 0b0_0110)
        cpu.step
      end

      it 'calls the handler of the one with the highest priority' do
        expect(cpu.registers).to eq(registers.with(program_counter: 0x0048, stack_pointer: 0xCFFE))
      end

      it 'takes 5 machine cycles, and pushes the program counter in the last two' do
        idle = [nil, nil, '---']

        expect(bus.cycles).to eq([idle, idle, idle, [0xCFFF, 0xC1, '-wm'], [0xCFFE, 0x23, '-wm']])
      end

      it 'discards the request that it answers, and takes no more interrupts', :aggregate_failures do
        expect(interrupts.pending).to eq(0b0_0100)
        expect(cpu).not_to be_interrupts_enabled
      end
    end

    # The last push ends at the dot 20. Gambatte's `irq_precedence/late_m0irq_retrigger_2` judges the 3 dots:
    # https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests
    context 'when a device requests the same interrupt again as its handler is called' do
      subject(:cpu) { described_class.new(bus: FlatBus.new({}), interrupts:, interrupts_enabled: true) }

      let(:device) { instance_double(Ruby::Gbc::Timer, deadline: Ruby::Gbc::NEVER, catch_up: nil) }

      before do
        interrupts.write(0xFFFF, 0b0_0100)
        interrupts.write(0xFF0F, 0b0_0100)
        interrupts.attach(device)
      end

      context 'and the request comes 3 dots after the last push' do
        before do
          allow(device).to receive(:catch_up)
            .with(23)
            .and_invoke(->(_dot) { interrupts.request(0b0_0100) }, ->(_dot) {})
        end

        it 'discards that request too' do
          cpu.step
          interrupts.catch_up_devices(23)

          expect(interrupts.pending).to eq(0)
        end
      end

      context 'and the request comes later' do
        before do
          allow(device).to receive(:catch_up)
            .with(24)
            .and_invoke(->(_dot) { interrupts.request(0b0_0100) }, ->(_dot) {})
        end

        it 'keeps that request' do
          cpu.step
          interrupts.catch_up_devices(24)

          expect(interrupts.pending).to eq(0b0_0100)
        end
      end
    end

    # The interrupts enabled by EI wait for the instruction after it, which still runs:
    # https://github.com/AntonioND/giibiiadvance/blob/master/docs/TCAGBD.pdf, 4.6.
    context 'when an interrupt is pending, and EI has just run' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0xFB, 0x0001 => 0x04), interrupts:) }

      before do
        interrupts.write(0xFFFF, 0b0_0001)
        interrupts.write(0xFF0F, 0b0_0001)
        cpu.step
      end

      it 'runs one more instruction, and only then calls the handler', :aggregate_failures do
        expect { cpu.step }.to change { cpu.registers.register_b }.from(0).to(1)
        expect { cpu.step }.to change { cpu.registers.program_counter }.from(0x0002).to(0x0040)
      end
    end

    # The stack can be at $0000, and then the push of the high byte writes to IE:
    # https://github.com/Gekkio/mooneye-test-suite/blob/main/acceptance/interrupts/ie_push.s
    context 'when the push of the high byte changes IE' do
      subject(:cpu) { described_class.new(bus:, interrupts:, registers:, interrupts_enabled: true) }

      let(:bus) do
        cartridge = Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build)

        Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge))
      end

      before { bus.connect(Ruby::Gbc::InterruptController::ADDRESSES, interrupts) }

      context 'and no requested interrupt is enabled any more' do
        let(:registers) { described_class::Registers.new(program_counter: 0x0200, stack_pointer: 0x0000) }

        before do
          interrupts.write(0xFFFF, 0b0_0100)
          interrupts.write(0xFF0F, 0b0_0100)
        end

        it 'goes to $0000, keeps the request, and takes no more interrupts', :aggregate_failures do
          cpu.step

          expect(cpu.registers.program_counter).to eq(0x0000)
          expect(interrupts.read(0xFF0F)).to eq(0b1110_0100)
          expect(cpu).not_to be_interrupts_enabled
        end
      end

      context 'and another requested interrupt is still enabled' do
        let(:registers) { described_class::Registers.new(program_counter: 0x0200, stack_pointer: 0x0000) }

        before do
          interrupts.write(0xFFFF, 0b0_0011)
          interrupts.write(0xFF0F, 0b0_0011)
        end

        it 'calls the handler of that one, and keeps the other request', :aggregate_failures do
          cpu.step

          expect(cpu.registers.program_counter).to eq(0x0048)
          expect(interrupts.read(0xFF0F)).to eq(0b1110_0001)
        end
      end
    end

    # Too late: the same test, round 3.
    context 'when the push of the low byte changes IE' do
      subject(:cpu) { described_class.new(bus:, interrupts:, registers:, interrupts_enabled: true) }

      let(:registers) { described_class::Registers.new(program_counter: 0x0235, stack_pointer: 0x0001) }
      let(:bus) do
        cartridge = Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build)

        Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge))
      end

      before do
        bus.connect(Ruby::Gbc::InterruptController::ADDRESSES, interrupts)
        interrupts.write(0xFFFF, 0b0_1000)
        interrupts.write(0xFF0F, 0b0_1000)
      end

      it 'calls the handler all the same' do
        cpu.step

        expect(cpu.registers.program_counter).to eq(0x0058)
      end
    end

    # SameBoy, GB_cpu_run and cycle_write_if: https://github.com/LIJI32/SameBoy/blob/master/Core/sm83_cpu.c. No test ROM
    # that we found judges it.
    context 'when the push of the low byte changes IF' do
      subject(:cpu) { described_class.new(bus:, interrupts:, registers:, interrupts_enabled: true) }

      let(:registers) { described_class::Registers.new(program_counter: 0xC100, stack_pointer: 0xFF11) }
      let(:bus) do
        cartridge = Ruby::Gbc::Cartridge::Loader.from_bytes(RomImage.build)

        Ruby::Gbc::Bus.new(mapper: Ruby::Gbc::Mappers.build(cartridge))
      end

      before do
        bus.connect(Ruby::Gbc::InterruptController::ADDRESSES, interrupts)
        interrupts.write(0xFFFF, 0b0_0100)
        interrupts.write(0xFF0F, 0b0_0100)
      end

      it 'calls the handler of the interrupt requested before, and leaves in IF what was pushed', :aggregate_failures do
        cpu.step

        expect(cpu.registers.program_counter).to eq(0x0050)
        expect(interrupts.read(0xFF0F)).to eq(0b1110_0000)
      end
    end

    context 'when the CPU is halted' do
      context 'and an interrupt is requested, but not enabled' do
        subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0x76), interrupts:, interrupts_enabled: true) }

        before do
          cpu.step
          interrupts.write(0xFF0F, 0b0_0001)
          cpu.step
        end

        it { expect(cpu).to be_halted }
      end

      # The request is not answered: the program goes on after HALT. Waking up takes no time of its own
      # (plans/06-interrupts-halt-and-serial.md, decision 4).
      context 'and an interrupt is pending, but the CPU does not take interrupts' do
        subject(:cpu) { described_class.new(bus:, interrupts:, interrupts_enabled: false) }

        let(:bus) { FlatBus.new(0x0000 => 0x76, 0x0001 => 0x04) }

        before do
          cpu.step
          interrupts.write(0xFFFF, 0b0_0001)
          interrupts.write(0xFF0F, 0b0_0001)
          cpu.step
        end

        it 'wakes up and runs the next instruction', :aggregate_failures do
          expect(cpu).to be_running
          expect(cpu).not_to be_halted
          expect(cpu.registers).to eq(described_class::Registers.new(register_b: 1, program_counter: 0x0002))
          expect(bus.cycles).to eq([[0x0000, 0x76, 'r-m'], [0x0001, 0x04, 'r-m']])
          expect(interrupts.pending).to eq(0b0_0001)
        end
      end

      context 'and an interrupt is pending, and the CPU takes interrupts' do
        subject(:cpu) { described_class.new(bus:, interrupts:, registers:, interrupts_enabled: true) }

        let(:bus) { FlatBus.new(0x0000 => 0x76) }
        let(:registers) { described_class::Registers.new(stack_pointer: 0xD000) }

        before do
          cpu.step
          interrupts.write(0xFFFF, 0b0_0001)
          interrupts.write(0xFF0F, 0b0_0001)
          cpu.step
        end

        it 'wakes up and calls the handler, which comes back to the instruction after HALT', :aggregate_failures do
          expect(cpu).to be_running
          expect(cpu.registers.program_counter).to eq(0x0040)
          expect(bus.bytes.values_at(0xCFFE, 0xCFFF)).to eq([0x01, 0x00])
          expect(bus.cycles.size).to eq(6)
        end
      end
    end

    # The defect of HALT: https://gbdev.io/pandocs/halt.html#halt-bug
    context 'when HALT runs with an interrupt pending, and the CPU does not take interrupts' do
      before do
        interrupts.write(0xFFFF, 0b0_0001)
        interrupts.write(0xFF0F, 0b0_0001)
      end

      context 'and an instruction of 1 byte comes after it' do
        subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0x76, 0x0001 => 0x04), interrupts:) }

        it 'does not rest, and runs that instruction twice', :aggregate_failures do
          cpu.step
          expect(cpu).to be_running

          2.times { cpu.step }
          expect(cpu.registers).to eq(described_class::Registers.new(register_b: 2, program_counter: 0x0002))
        end
      end

      # The example of TCAGBD, 4.10: LD A, $14 becomes LD A, $3E and INC D.
      context 'and an instruction of 2 bytes comes after it' do
        subject(:cpu) do
          described_class.new(bus: FlatBus.new(0x0000 => 0x76, 0x0001 => 0x3E, 0x0002 => 0x14), interrupts:)
        end

        it 'reads the opcode again as the second byte' do
          3.times { cpu.step }

          expect(cpu.registers)
            .to eq(described_class::Registers.new(accumulator: 0x3E, register_d: 1, program_counter: 0x0003))
        end
      end

      context 'and RST comes after it' do
        subject(:cpu) { described_class.new(bus:, interrupts:, registers:) }

        let(:bus) { FlatBus.new(0x0000 => 0x76, 0x0001 => 0xFF) }
        let(:registers) { described_class::Registers.new(stack_pointer: 0xD000) }

        it 'leaves the address of RST itself to come back to' do
          2.times { cpu.step }

          expect(bus.bytes.values_at(0xCFFE, 0xCFFF)).to eq([0x01, 0x00])
        end
      end

      # The second HALT has the defect too, so the program counter stays on it for as long as the interrupt is pending.
      context 'and another HALT comes after it' do
        subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0x76, 0x0001 => 0x76), interrupts:) }

        it 'runs the second one again and again', :aggregate_failures do
          4.times { cpu.step }

          expect(cpu).to be_running
          expect(cpu.registers.program_counter).to eq(0x0001)
        end
      end
    end

    # The interrupt is taken, and comes back to HALT itself, which then waits for another:
    # https://github.com/LIJI32/SameSuite/blob/master/interrupt/ei_delay_halt.asm
    context 'when HALT runs right after EI, with an interrupt pending' do
      subject(:cpu) { described_class.new(bus:, interrupts:, registers:) }

      let(:bus) { FlatBus.new(0x0000 => 0x00, 0x0001 => 0xFB, 0x0002 => 0x76) }
      let(:registers) { described_class::Registers.new(stack_pointer: 0xD000) }

      before do
        interrupts.write(0xFFFF, 0b0_0001)
        interrupts.write(0xFF0F, 0b0_0001)
      end

      it 'calls the handler, and leaves the address of HALT to come back to', :aggregate_failures do
        4.times { cpu.step }

        expect(cpu.registers.program_counter).to eq(0x0040)
        expect(bus.bytes.values_at(0xCFFE, 0xCFFF)).to eq([0x02, 0x00])
      end
    end

    # https://gbdev.io/pandocs/Reducing_Power_Consumption.html, the chart: the console stops, and the second byte is left
    # to run as an instruction. Only a button wakes it up.
    context 'when STOP runs with an interrupt pending' do
      subject(:cpu) { described_class.new(bus:, interrupts:) }

      let(:bus) { FlatBus.new(0x0000 => 0x10, 0x0001 => 0x04) }

      before do
        interrupts.write(0xFFFF, 0b0_0001)
        interrupts.write(0xFF0F, 0b0_0001)
        cpu.step
      end

      it 'has 1 byte, and stops', :aggregate_failures do
        expect(cpu.registers.program_counter).to eq(0x0001)
        expect(bus.cycles).to eq([[0x0000, 0x10, 'r-m']])
        expect { cpu.step }.not_to change(cpu, :stopped?).from(true)
      end
    end

    # The same chart: STOP is then a NOP.
    context 'when STOP runs with an interrupt pending and a selected button held' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0x10, 0x0001 => 0x04), interrupts:, joypad:) }

      let(:joypad) { Ruby::Gbc::Joypad.new(interrupts:) }

      it 'has 1 byte, and the CPU goes on', :aggregate_failures do
        joypad.buttons = Ruby::Gbc::Joypad::A
        interrupts.write(0xFFFF, 0b1_0000)

        expect { cpu.step }.not_to change(cpu, :running?).from(true)

        cpu.step

        expect(cpu.registers).to have_attributes(register_b: 1, program_counter: 0x0002)
      end
    end

    # The same chart, on the Color: a program prepared a change of speed. The second byte here is INC B.
    context 'when STOP runs with a change of speed prepared' do
      subject(:cpu) { described_class.new(bus:, interrupts:, joypad:).tap { |cpu| cpu.speed_switch = speed_switch } }

      let(:bus) { FlatBus.new(0x0000 => 0x10, 0x0001 => 0x04) }
      let(:joypad) { Ruby::Gbc::Joypad.new(interrupts:) }
      let(:speed_switch) do
        instance_double(
          Ruby::Gbc::Cgb::SpeedSwitch,
          armed?: true,
          double?: true,
          pause_over?: false,
          change: nil,
          end_pause: nil
        )
      end

      context 'and a selected button held' do
        it 'halts, and leaves the speed as it was', :aggregate_failures do
          joypad.buttons = Ruby::Gbc::Joypad::A
          cpu.step

          expect(speed_switch).not_to have_received(:change)
          expect(cpu).to be_halted
        end
      end

      context 'and an interrupt pending' do
        before do
          interrupts.write(0xFFFF, 0b0_0001)
          interrupts.write(0xFF0F, 0b0_0001)
        end

        it 'has 1 byte, changes the speed, and goes on with no pause', :aggregate_failures do
          2.times { cpu.step }

          expect(speed_switch).to have_received(:change).with(pause: false)
          expect(cpu).to be_running
          expect(cpu.registers).to have_attributes(register_b: 1, program_counter: 0x0002)
        end
      end

      context 'and nothing else' do
        before { cpu.step }

        it 'has 2 bytes, changes the speed, and rests as after HALT', :aggregate_failures do
          expect(speed_switch).to have_received(:change).with(pause: true)
          expect(cpu.registers).to have_attributes(register_b: 0, program_counter: 0x0002)
          expect(cpu).to be_halted
          expect(cpu).not_to be_stopped
        end

        it 'goes on when the pause is over', :aggregate_failures do
          expect { cpu.step }.not_to change(cpu, :running?).from(false)
          allow(speed_switch).to receive(:pause_over?).and_return(true)
          expect { cpu.step }.to change(cpu, :running?).to(true)
          expect(speed_switch).to have_received(:end_pause)
        end

        it 'goes on when an interrupt comes before', :aggregate_failures do
          interrupts.write(0xFFFF, 0b0_0001)
          interrupts.write(0xFF0F, 0b0_0001)

          expect { cpu.step }.to change(cpu, :running?).to(true)
          expect(speed_switch).to have_received(:end_pause)
        end
      end
    end

    # The same ROMs as above, with `ds` in their names.
    context 'when a device requests the same interrupt again as its handler is called at double speed' do
      subject(:cpu) do
        described_class
          .new(bus:, interrupts:, interrupts_enabled: true)
          .tap { |cpu| cpu.speed_switch = speed_switch }
      end

      let(:bus) { FlatBus.new(0x0000 => 0x10) }
      let(:speed_switch) do
        instance_double(
          Ruby::Gbc::Cgb::SpeedSwitch,
          armed?: true,
          double?: true,
          pause_over?: false,
          change: nil,
          end_pause: nil
        )
      end

      before do
        allow(interrupts).to receive(:acknowledge).and_call_original
        cpu.step
        interrupts.write(0xFFFF, 0b0_0010)
        interrupts.write(0xFF0F, 0b0_0010)
        cpu.step
      end

      it 'discards only what came until the last push' do
        expect(interrupts).to have_received(:acknowledge).with(0b0_0010, bus.elapsed_dots)
      end
    end

    context 'when a device requests the same interrupt again as its handler is called at normal speed again' do
      subject(:cpu) do
        described_class
          .new(bus:, interrupts:, interrupts_enabled: true)
          .tap { |cpu| cpu.speed_switch = speed_switch }
      end

      let(:bus) { FlatBus.new(0x0000 => 0x10) }
      let(:speed_switch) do
        instance_double(
          Ruby::Gbc::Cgb::SpeedSwitch,
          armed?: true,
          double?: false,
          pause_over?: false,
          change: nil,
          end_pause: nil
        )
      end

      before do
        allow(interrupts).to receive(:acknowledge).and_call_original
        cpu.step
        interrupts.write(0xFFFF, 0b0_0010)
        interrupts.write(0xFF0F, 0b0_0010)
        cpu.step
      end

      it 'discards what comes until 3 dots after the last push' do
        expect(interrupts).to have_received(:acknowledge).with(0b0_0010, bus.elapsed_dots + 3)
      end
    end

    context 'when an undefined opcode locked the CPU up, and an interrupt is pending' do
      subject(:cpu) { described_class.new(bus: FlatBus.new(0x0000 => 0xD3), interrupts:, interrupts_enabled: true) }

      before do
        cpu.step
        interrupts.write(0xFFFF, 0b0_0001)
        interrupts.write(0xFF0F, 0b0_0001)
      end

      it('takes no interrupt') { expect { cpu.step }.not_to change(cpu, :registers) }
    end
  end
end

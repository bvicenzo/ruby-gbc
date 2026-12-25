# frozen_string_literal: true

# How the CPU gives the bus up to the DMA that copies to video RAM (https://gbdev.io/pandocs/VDMA.html). The order of
# things is in no document: plans/29-vram-dma.md, decisions 2 and 5, and Gambatte's `dma` ROMs judge it
# (https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests/dma).
RSpec.describe Ruby::Gbc::Cpu do
  # The programs here are INC B and INC C, $04 and $0C.
  describe '#make_way_for_copy' do
    subject(:cpu) { described_class.new(bus:, interrupts:, registers:).tap { |cpu| cpu.video_dma = video_dma } }

    let(:interrupts) { Ruby::Gbc::InterruptController.new }
    let(:registers) { described_class::Registers.new(stack_pointer: 0xD000) }
    let(:video_dma) { instance_double(Ruby::Gbc::Cgb::VideoDma, run: nil) }

    context 'when the CPU has not read the next opcode' do
      let(:bus) { FlatBus.new(0x0000 => 0x04, 0x0001 => 0x0C) }

      it 'reads it before the copy, which may change what is there', :aggregate_failures do
        allow(video_dma).to receive(:run) { bus.bytes[0x0000] = 0x0C }
        cpu.make_way_for_copy
        expect(bus.cycles).to eq([[0x0000, 0x04, 'r-m']])

        cpu.step
        expect(cpu.registers).to have_attributes(register_b: 1, register_c: 0, program_counter: 0x0001)
      end

      it 'takes one more machine cycle when the CPU goes on' do
        cpu.make_way_for_copy

        expect { cpu.step }.to change { bus.cycles.size }.from(1).to(2)
      end

      it 'runs that opcode only once' do
        cpu.make_way_for_copy
        2.times { cpu.step }

        expect(cpu.registers).to have_attributes(register_b: 1, register_c: 1, program_counter: 0x0002)
      end
    end

    context 'when an interrupt comes during the copy' do
      let(:bus) { FlatBus.new(0x0000 => 0xFB, 0x0001 => 0x04, 0x0002 => 0x0C) }

      before do
        2.times { cpu.step }
        cpu.make_way_for_copy
        interrupts.write(0xFFFF, 0b0_0001)
        interrupts.write(0xFF0F, 0b0_0001)
        cpu.step
      end

      it 'gives the opcode up, and leaves its address to come back to', :aggregate_failures do
        expect(cpu.registers).to have_attributes(register_c: 0, program_counter: 0x0040)
        expect(bus.bytes.values_at(0xCFFE, 0xCFFF)).to eq([0x02, 0x00])
      end
    end

    context 'when EI ran just before' do
      let(:bus) { FlatBus.new(0x0000 => 0xFB, 0x0001 => 0x04) }

      it 'runs the instruction after EI, and only then takes interrupts', :aggregate_failures do
        cpu.step
        cpu.make_way_for_copy
        cpu.step

        expect(cpu.registers.register_b).to eq(1)
        expect(cpu).to be_interrupts_enabled
      end
    end

    # The defect of HALT: https://gbdev.io/pandocs/halt.html#halt-bug
    context 'when the CPU has the next opcode already' do
      let(:bus) { FlatBus.new(0x0000 => 0x76, 0x0001 => 0x04) }

      before do
        interrupts.write(0xFFFF, 0b0_0001)
        interrupts.write(0xFF0F, 0b0_0001)
        cpu.step
        cpu.make_way_for_copy
      end

      it 'reads nothing, and still runs it twice', :aggregate_failures do
        expect(bus.cycles.last).to eq(FlatBus::IDLE_CYCLE)
        2.times { cpu.step }
        expect(cpu.registers).to have_attributes(register_b: 2, program_counter: 0x0002)
      end
    end
  end

  describe '#next_instruction' do
    subject(:cpu) { described_class.new(bus:, interrupts:, registers:).tap { |cpu| cpu.video_dma = video_dma } }

    let(:interrupts) { Ruby::Gbc::InterruptController.new }
    let(:registers) { described_class::Registers.new(program_counter: 0x0010) }
    let(:video_dma) { instance_double(Ruby::Gbc::Cgb::VideoDma, run: nil) }

    context 'when the CPU has not read the next opcode' do
      let(:bus) { FlatBus.new({}) }

      it('is where the program counter is') { expect(cpu.next_instruction).to eq(0x0010) }
    end

    context 'when the CPU read it before a copy' do
      let(:bus) { FlatBus.new({}) }

      before { cpu.make_way_for_copy }

      it 'is where it read it, and not where the program counter is', :aggregate_failures do
        expect(cpu.next_instruction).to eq(0x0010)
        expect(cpu.registers.program_counter).to eq(0x0011)
      end
    end

    # The defect of HALT: https://gbdev.io/pandocs/halt.html#halt-bug
    context 'when HALT read it ahead' do
      let(:bus) { FlatBus.new(0x0010 => 0x76) }

      before do
        interrupts.write(0xFFFF, 0b0_0001)
        interrupts.write(0xFF0F, 0b0_0001)
        cpu.step
      end

      it('is where the program counter stayed') { expect(cpu.next_instruction).to eq(0x0011) }
    end
  end

  describe '#handler_next?' do
    subject(:cpu) do
      described_class
        .new(bus: FlatBus.new(0x0000 => 0x76, 0x0001 => 0x04), interrupts:, interrupts_enabled: true)
        .tap { |cpu| cpu.video_dma = video_dma }
    end

    let(:interrupts) { Ruby::Gbc::InterruptController.new }

    before do
      cpu.step
      interrupts.write(0xFFFF, 0b0_0001)
      interrupts.write(0xFF0F, 0b0_0001)
    end

    context 'when a copy waited for the CPU to wake up from HALT' do
      let(:video_dma) { instance_double(Ruby::Gbc::Cgb::VideoDma, cpu_rests: nil, waiting?: true) }

      it('is false, because the instruction after HALT comes first') { expect(cpu).not_to be_handler_next }
    end

    context 'when no copy waited' do
      let(:video_dma) { instance_double(Ruby::Gbc::Cgb::VideoDma, cpu_rests: nil, waiting?: false) }

      it { expect(cpu).to be_handler_next }
    end
  end

  # HALT, STOP with a change of speed, and an undefined opcode put the CPU to rest.
  describe '#step' do
    subject(:cpu) do
      described_class.new(bus:, interrupts:, interrupts_enabled:, registers:).tap do |cpu|
        cpu.video_dma = video_dma
        cpu.speed_switch = speed_switch
      end
    end

    let(:interrupts) { Ruby::Gbc::InterruptController.new }
    let(:registers) { described_class::Registers.new(stack_pointer: 0xD000) }

    context 'when an undefined opcode locks the CPU up' do
      let(:bus) { FlatBus.new(0x0000 => 0xD3) }
      let(:speed_switch) { described_class::NoSpeedSwitch.new }
      let(:interrupts_enabled) { false }
      let(:video_dma) { instance_double(Ruby::Gbc::Cgb::VideoDma, cpu_rests: nil, waiting?: false) }

      it 'tells the DMA, which would wait for ever for the CPU to make way' do
        cpu.step

        expect(video_dma).to have_received(:cpu_rests).with(4)
      end
    end

    context 'when HALT runs, and no copy was about to start' do
      let(:bus) { FlatBus.new(0x0000 => 0x76, 0x0001 => 0x04, 0x0002 => 0x0C) }
      let(:speed_switch) { described_class::NoSpeedSwitch.new }
      let(:interrupts_enabled) { false }

      context 'and none has to start when the CPU wakes up' do
        let(:video_dma) do
          instance_double(
            Ruby::Gbc::Cgb::VideoDma,
            cpu_rests: nil,
            waiting?: false,
            cpu_wakes: nil,
            requested?: false,
            run: nil
          )
        end

        before do
          cpu.step
          interrupts.write(0xFFFF, 0b0_0001)
          interrupts.write(0xFF0F, 0b0_0001)
          cpu.step
        end

        it 'tells the DMA about the end of the next machine cycle, both times', :aggregate_failures do
          expect(video_dma).to have_received(:cpu_rests).with(8)
          expect(video_dma).to have_received(:cpu_wakes).with(8)
        end

        it 'goes on with no copy', :aggregate_failures do
          expect(video_dma).not_to have_received(:run)
          expect(cpu.registers).to have_attributes(register_b: 1, program_counter: 0x0002)
        end
      end

      context 'and one has to start when the CPU wakes up' do
        let(:video_dma) do
          instance_double(
            Ruby::Gbc::Cgb::VideoDma,
            cpu_rests: nil,
            waiting?: false,
            cpu_wakes: nil,
            requested?: true,
            run: nil
          )
        end

        before do
          cpu.step
          interrupts.write(0xFFFF, 0b0_0001)
          interrupts.write(0xFF0F, 0b0_0001)
          cpu.step
        end

        it 'reads the next opcode, makes way, and runs it once', :aggregate_failures do
          expect(video_dma).to have_received(:run).once
          expect(bus.cycles.last(2)).to eq([[0x0001, 0x04, 'r-m'], FlatBus::IDLE_CYCLE])
          expect(cpu.registers).to have_attributes(register_b: 1, program_counter: 0x0002)
        end
      end
    end

    # The CPU had read the opcode after HALT for the copy, and the program counter had not moved.
    context 'when HALT runs as a copy was about to start' do
      let(:bus) { FlatBus.new(0x0000 => 0x76, 0x0001 => 0x04, 0x0002 => 0x0C) }
      let(:speed_switch) { described_class::NoSpeedSwitch.new }
      let(:video_dma) do
        instance_double(
          Ruby::Gbc::Cgb::VideoDma,
          cpu_rests: nil,
          waiting?: true,
          cpu_wakes: nil,
          requested?: true,
          run: nil
        )
      end

      before do
        cpu.step
        interrupts.write(0xFFFF, 0b0_0001)
        interrupts.write(0xFF0F, 0b0_0001)
      end

      context 'and the CPU does not take interrupts' do
        let(:interrupts_enabled) { false }

        it 'makes way when it wakes up, and runs the next instruction twice', :aggregate_failures do
          2.times { cpu.step }

          expect(video_dma).to have_received(:run).once
          expect(cpu.registers).to have_attributes(register_b: 2, program_counter: 0x0002)
        end
      end

      context 'and the CPU takes interrupts' do
        let(:interrupts_enabled) { true }

        it 'runs one instruction before it calls the handler', :aggregate_failures do
          cpu.step
          expect(cpu.registers).to have_attributes(register_b: 1, program_counter: 0x0001)

          cpu.step
          expect(cpu.registers.program_counter).to eq(0x0040)
          expect(bus.bytes.values_at(0xCFFE, 0xCFFF)).to eq([0x01, 0x00])
        end
      end
    end

    # The byte after STOP is then what the CPU has read.
    context 'when STOP changes the speed as a copy was about to start' do
      let(:bus) { FlatBus.new(0x0000 => 0x10, 0x0001 => 0x04, 0x0002 => 0x0C) }
      let(:speed_switch) do
        instance_double(
          Ruby::Gbc::Cgb::SpeedSwitch,
          armed?: true,
          pause_over?: true,
          change: nil,
          end_pause: nil
        )
      end
      let(:interrupts_enabled) { false }
      let(:video_dma) do
        instance_double(
          Ruby::Gbc::Cgb::VideoDma,
          cpu_rests: nil,
          waiting?: true,
          cpu_wakes: nil,
          requested?: false,
          run: nil
        )
      end

      it 'tells the DMA before the speed changes, and then runs that byte', :aggregate_failures do
        cpu.step
        expect(video_dma).to have_received(:cpu_rests).with(8).ordered
        expect(speed_switch).to have_received(:change).with(pause: true).ordered

        cpu.step
        expect(cpu.registers).to have_attributes(register_b: 1, program_counter: 0x0002)
      end
    end

    context 'when STOP stops the console' do
      let(:bus) { FlatBus.new(0x0000 => 0x10, 0x0001 => 0x00, 0x0002 => 0x0C) }
      let(:speed_switch) { described_class::NoSpeedSwitch.new }
      let(:interrupts_enabled) { false }
      let(:video_dma) { instance_double(Ruby::Gbc::Cgb::VideoDma, cpu_rests: nil, waiting?: false) }

      it 'tells the DMA that the CPU rests', :aggregate_failures do
        cpu.step

        expect(video_dma).to have_received(:cpu_rests).with(8)
        expect(cpu).to be_stopped
      end
    end
  end
end

# frozen_string_literal: true

require 'ruby/gbc/frontends/driver'
require 'ruby/gbc/frontends/headless'
require 'ruby/gbc/frontends/jit'

RSpec.describe Ruby::Gbc::Frontends::Driver do
  describe '#run' do
    subject(:driver) { described_class.new(console:, frontend:, jit:) }

    let(:console) do
      instance_double(Ruby::Gbc::Console, 'buttons=': nil, run_frame: nil, frame_buffer: :the_picture)
    end
    let(:jit) { instance_double(Ruby::Gbc::Frontends::Jit, start: nil) }

    context 'when the frontend is closed from the start' do
      let(:frontend) { instance_double(Ruby::Gbc::Frontends::Headless, closed?: true) }

      it 'runs nothing' do
        driver.run

        expect(console).not_to have_received(:run_frame)
      end
    end

    context 'when the frontend closes after one frame' do
      let(:frontend) { instance_double(Ruby::Gbc::Frontends::Headless, buttons: 0b1000, present: nil) }

      before { allow(frontend).to receive(:closed?).and_return(false, true) }

      it 'gives it the buttons, runs the frame, and hands its picture over', :aggregate_failures do
        driver.run

        expect(console).to have_received(:buttons=).with(0b1000).ordered
        expect(console).to have_received(:run_frame).once.ordered
        expect(frontend).to have_received(:present).with(:the_picture).once.ordered
      end
    end

    context 'when the buttons change from one frame to the next' do
      let(:frontend) { instance_double(Ruby::Gbc::Frontends::Headless, present: nil) }

      before do
        allow(frontend).to receive(:closed?).and_return(false, false, true)
        allow(frontend).to receive(:buttons).and_return(0b0001, 0b1000)
      end

      it 'asks for them before each frame', :aggregate_failures do
        driver.run

        expect(console).to have_received(:buttons=).with(0b0001).ordered
        expect(console).to have_received(:buttons=).with(0b1000).ordered
      end
    end

    # docs/benchmarks.md, "The JIT starts late"
    context 'when the run has 60 frames' do
      let(:frontend) { Ruby::Gbc::Frontends::Headless.new(frames: 60, script: Ruby::Gbc::Joypad::Script.new([])) }

      before { allow(console).to receive(:frame_buffer).and_return([]) }

      it 'never starts the JIT' do
        driver.run

        expect(jit).not_to have_received(:start)
      end
    end

    context 'when the run is longer than 60 frames' do
      let(:frontend) { Ruby::Gbc::Frontends::Headless.new(frames: 61, script: Ruby::Gbc::Joypad::Script.new([])) }

      before { allow(console).to receive(:frame_buffer).and_return([]) }

      it 'starts the JIT once' do
        driver.run

        expect(jit).to have_received(:start).once
      end
    end
  end
end

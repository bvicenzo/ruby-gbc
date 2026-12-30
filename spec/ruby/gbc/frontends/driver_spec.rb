# frozen_string_literal: true

require 'ruby/gbc/frontends/driver'
require 'ruby/gbc/frontends/headless'
require 'ruby/gbc/frontends/jit'
require 'ruby/gbc/saves'

RSpec.describe Ruby::Gbc::Frontends::Driver do
  describe '#run' do
    subject(:driver) { described_class.new(console:, frontend:, jit:) }

    let(:console) do
      instance_double(
        Ruby::Gbc::Console,
        'buttons=': nil,
        run_frame: nil,
        frame_buffer: :the_picture,
        samples: :the_sound
      )
    end
    let(:jit) { instance_double(Ruby::Gbc::Frontends::Jit, interpreted_frames: 60, start: nil, allow_compiling: nil) }

    context 'when the frontend is closed from the start' do
      let(:frontend) { instance_double(Ruby::Gbc::Frontends::Headless, closed?: true) }

      it 'runs nothing' do
        driver.run

        expect(console).not_to have_received(:run_frame)
      end
    end

    context 'when the frontend closes after one frame' do
      let(:frontend) do
        instance_double(Ruby::Gbc::Frontends::Headless, buttons: 0b1000, play: nil, present: nil, paused?: false)
      end

      before { allow(frontend).to receive(:closed?).and_return(false, true) }

      it 'lets the JIT compile, gives the buttons, runs the frame, and hands over what it made', :aggregate_failures do
        driver.run

        expect(jit).to have_received(:allow_compiling).once.ordered
        expect(console).to have_received(:buttons=).with(0b1000).ordered
        expect(console).to have_received(:run_frame).once.ordered
        expect(frontend).to have_received(:play).with(:the_sound).once.ordered
        expect(frontend).to have_received(:present).with(:the_picture).once.ordered
      end
    end

    context 'when the buttons change from one frame to the next' do
      let(:frontend) { instance_double(Ruby::Gbc::Frontends::Headless, play: nil, present: nil, paused?: false) }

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

    context 'when the frontend is paused' do
      let(:frontend) { instance_double(Ruby::Gbc::Frontends::Headless, play: nil, present: nil, paused?: true) }

      before { allow(frontend).to receive(:closed?).and_return(false, false, true) }

      it 'hands the same picture over, and runs, compiles and plays nothing', :aggregate_failures do
        driver.run

        expect(console).not_to have_received(:run_frame)
        expect(jit).not_to have_received(:allow_compiling)
        expect(frontend).not_to have_received(:play)
        expect(frontend).to have_received(:present).with(:the_picture).twice
      end
    end

    context 'when somebody follows the run' do
      subject(:followed_driver) { described_class.new(console:, frontend:, jit:, follower:) }

      let(:frontend) { instance_double(Ruby::Gbc::Frontends::Headless, buttons: 0, play: nil, present: nil) }
      let(:follower) { instance_double(Ruby::Gbc::Saves::BatteryKeeper, frame_ended: nil, finish: nil) }

      before do
        allow(frontend).to receive(:closed?).and_return(false, false, false, true)
        allow(frontend).to receive(:paused?).and_return(false, true, false)
      end

      it 'tells them of each frame that it runs, and of none while it is paused', :aggregate_failures do
        followed_driver.run

        expect(console).to have_received(:run_frame).twice
        expect(follower).to have_received(:frame_ended).twice
        expect(follower).to have_received(:finish).once
      end

      it 'tells them of the end when something stops it half way', :aggregate_failures do
        allow(console).to receive(:run_frame).and_raise(Interrupt)

        expect { followed_driver.run }.to raise_error(Interrupt)
        expect(follower).to have_received(:finish).once
      end
    end

    context 'when the JIT needs no interpreted frames' do
      let(:frontend) { instance_double(Ruby::Gbc::Frontends::Headless, buttons: 0, play: nil, present: nil) }

      before do
        allow(jit).to receive(:interpreted_frames).and_return(0)
        allow(frontend).to receive(:closed?).and_return(false, false, true)
        allow(frontend).to receive(:paused?).and_return(true, false)
      end

      it 'starts it right before the first frame, and lets it compile already in that one', :aggregate_failures do
        driver.run

        expect(jit).to have_received(:start).ordered
        expect(jit).to have_received(:allow_compiling).ordered
        expect(console).to have_received(:run_frame).ordered
      end
    end

    # A pause counts for nothing: neither to start the JIT before its time, nor to miss it.
    context 'when the frontend is paused between two frames, and closes before the frame 61' do
      let(:frontend) { instance_double(Ruby::Gbc::Frontends::Headless, buttons: 0, play: nil, present: nil) }

      before do
        allow(frontend).to receive(:closed?).and_return(*Array.new(70, false), true)
        allow(frontend).to receive(:paused?).and_return(false, *Array.new(10, true), false)
      end

      it 'does not start the JIT', :aggregate_failures do
        driver.run

        expect(console).to have_received(:run_frame).exactly(60).times
        expect(jit).not_to have_received(:start)
      end
    end

    context 'when the frontend is paused as the frame 61 comes, and then goes on' do
      let(:frontend) { instance_double(Ruby::Gbc::Frontends::Headless, buttons: 0, play: nil, present: nil) }

      before do
        allow(frontend).to receive(:closed?).and_return(*Array.new(71, false), true)
        allow(frontend).to receive(:paused?).and_return(*Array.new(60, false), *Array.new(10, true), false)
      end

      it 'starts the JIT once' do
        driver.run

        expect(jit).to have_received(:start).once
      end
    end

    # docs/benchmarks.md, "The JIT starts late"
    context 'when the run has 60 frames' do
      let(:frontend) { Ruby::Gbc::Frontends::Headless.new(frames: 60, script: Ruby::Gbc::Joypad::Script.new([])) }

      before { allow(console).to receive_messages(frame_buffer: [], samples: []) }

      it 'never starts the JIT' do
        driver.run

        expect(jit).not_to have_received(:start)
      end
    end

    context 'when the run is longer than 60 frames' do
      let(:frontend) { Ruby::Gbc::Frontends::Headless.new(frames: 61, script: Ruby::Gbc::Joypad::Script.new([])) }

      before { allow(console).to receive_messages(frame_buffer: [], samples: []) }

      it 'starts the JIT once, and then lets it compile a little in each frame', :aggregate_failures do
        driver.run

        expect(jit).to have_received(:start).once
        expect(jit).to have_received(:allow_compiling).exactly(61).times
      end
    end
  end
end

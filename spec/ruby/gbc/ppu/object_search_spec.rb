# frozen_string_literal: true

# https://gbdev.io/pandocs/OAM.html. Y is the line of the object plus 16, and X its column plus 8. An object is told by
# its address in OAM, where each has 4 bytes: 0, 4, 8, and so on.
RSpec.describe Ruby::Gbc::Ppu::ObjectSearch do
  describe '#catch_up' do
    context 'when the line is above or below the object' do
      subject(:search) { described_class.new(ObjectMemoryImage.with([16 + 50, 80, 0, 0])) }

      it 'does not find it in the line before its first row' do
        search.start(49, 0)

        expect { search.catch_up(84) }.not_to change(search, :size).from(0)
      end

      it 'does not find it in the line after its last row' do
        search.start(58, 0)

        expect { search.catch_up(84) }.not_to change(search, :size).from(0)
      end
    end

    context 'when the line is one of the object' do
      subject(:search) { described_class.new(ObjectMemoryImage.with([0, 0, 0, 0], [16 + 50, 80, 0, 0])) }

      it 'finds its first row', :aggregate_failures do
        search.start(50, 0)
        search.catch_up(84)

        expect(search.size).to eq(1)
        expect([search.addresses.first, search.columns.first, search.rows.first]).to eq([4, 80, 0])
      end

      it 'finds its last row', :aggregate_failures do
        search.start(57, 0)
        search.catch_up(84)

        expect(search.size).to eq(1)
        expect(search.rows.first).to eq(7)
      end

      it 'forgets it when another line starts' do
        search.start(50, 0)
        search.catch_up(84)

        expect { search.start(51, 456) }.to change(search, :size).to(0)
      end
    end

    # https://gbdev.io/pandocs/LCDC.html#lcdc2--obj-size
    context 'when the objects are tall' do
      subject(:search) { described_class.new(ObjectMemoryImage.with([16 + 50, 80, 0, 0]), tall: true) }

      it 'finds the last of their 16 rows', :aggregate_failures do
        search.start(65, 0)
        search.catch_up(84)

        expect(search.size).to eq(1)
        expect(search.rows.first).to eq(15)
      end

      it 'does not find them in the line after it' do
        search.start(66, 0)

        expect { search.catch_up(84) }.not_to change(search, :size).from(0)
      end
    end

    context 'when the object is the last of the 40' do
      subject(:search) { described_class.new(ObjectMemoryImage.with(*Array.new(39) { [0] * 4 }, [16, 80, 0, 0])) }

      it 'finds it' do
        search.start(0, 0)
        search.catch_up(84)

        expect(search.addresses.first(search.size)).to eq([156])
      end
    end

    context 'when an object is partly above the screen' do
      subject(:search) { described_class.new(ObjectMemoryImage.with([10, 80, 0, 0])) }

      it 'finds the row that is in the first line' do
        search.start(0, 0)
        search.catch_up(84)

        expect(search.rows.first(search.size)).to eq([6])
      end
    end

    # https://gbdev.io/pandocs/OAM.html#drawing-priority
    context 'when a line has many objects' do
      subject(:search) do
        objects = [[16, 30], [15, 10], [14, 20], [13, 10]].map { |position| [*position, 0, 0] }

        described_class.new(ObjectMemoryImage.with(*objects))
      end

      it 'puts the leftmost first, and of two in the same column, the first in memory', :aggregate_failures do
        search.start(0, 0)
        search.catch_up(84)

        expect(search.addresses.first(search.size)).to eq([4, 12, 8, 0])
        expect(search.columns.first(search.size)).to eq([10, 10, 20, 30])
        expect(search.rows.first(search.size)).to eq([1, 3, 2, 0])
      end
    end

    # https://gbdev.io/pandocs/OAM.html#selection-priority
    context 'when a line has more than 10 objects' do
      subject(:search) do
        objects = Array.new(12) { |number| [16, 100 - number, 0, 0] }

        described_class.new(ObjectMemoryImage.with(*objects))
      end

      it 'keeps the first 10 in memory, and not the leftmost' do
        search.start(0, 0)
        search.catch_up(84)

        expect(search.addresses.first(search.size)).to eq([36, 32, 28, 24, 20, 16, 12, 8, 4, 0])
      end

      it 'creates no object' do
        expect do
          search.start(0, 0)
          search.catch_up(84)
        end.to allocate_nothing
      end
    end

    context 'when the first objects are out of the sides of the screen' do
      subject(:search) do
        objects = ([0, 168] * 6).map { |column| [16, column, 0, 0] }

        described_class.new(ObjectMemoryImage.with(*objects))
      end

      it 'counts them as any other' do
        search.start(0, 0)
        search.catch_up(84)

        expect(search.addresses.first(search.size)).to all(be < 40).and have_attributes(size: 10)
      end
    end

    # SameBoy looks at the object `n` in the dot 2 + 2n of a line (GB_display_run,
    # https://github.com/LIJI32/SameBoy/blob/master/Core/display.c), and Gambatte's `sprites/late_sizechange*` judge it.
    context 'when the search is in the middle' do
      subject(:search) { described_class.new(ObjectMemoryImage.with(*Array.new(5) { [16 + 1, 80, 0, 0] })) }

      it 'has the objects whose dot is over', :aggregate_failures do
        search.start(1, 456)

        expect { search.catch_up(456 + 2) }.not_to change(search, :size).from(0)
        expect { search.catch_up(456 + 3) }.to change(search, :size).to(1)
        expect { search.catch_up(456 + 4) }.not_to change(search, :size)
        expect { search.catch_up(456 + 5) }.to change(search, :size).to(2)
      end

      it 'does nothing before the line starts' do
        search.start(1, 456)

        expect { search.catch_up(300) }.not_to change(search, :size).from(0)
      end
    end

    context 'when the size changes in the middle' do
      subject(:search) { described_class.new(ObjectMemoryImage.with([16, 80, 0, 0], [16, 80, 0, 0])) }

      it 'uses in each object the size of its moment' do
        search.start(10, 0)
        search.catch_up(4)
        search.tall = true
        search.catch_up(84)

        expect(search.addresses.first(search.size)).to eq([4])
      end
    end
  end

  # Whoever changes OAM says so first. The search may remember what was there.
  describe '#catch_up_before_change' do
    context 'when OAM changes while the objects of a line are searched' do
      subject(:search) { described_class.new(object_bytes) }

      let(:object_bytes) { ObjectMemoryImage.with([16, 80, 0, 0], [0, 80, 0, 0]) }

      before do
        search.start(0, 0)
        search.catch_up_before_change(3)
      end

      it 'finds the objects whose dot is over as they were' do
        object_bytes[0] = 0
        search.catch_up(80)

        expect(search).to have_attributes(size: 1, addresses: start_with(0))
      end

      it 'finds the others as they are after it' do
        object_bytes[0] = 0
        object_bytes[4] = 16
        search.catch_up(80)

        expect(search).to have_attributes(size: 2, addresses: start_with(0, 4))
      end
    end

    context 'when a line in which nothing was found gets an object' do
      subject(:search) { described_class.new(object_bytes) }

      let(:object_bytes) { ObjectMemoryImage.with([0, 80, 0, 0]) }

      before do
        search.start(100, 0)
        search.catch_up(80)
        search.catch_up_before_change(80)
      end

      it 'finds it in the next frame' do
        object_bytes[0] = 100 + 16
        search.start(100, 456)

        expect { search.catch_up(456 + 80) }.to change(search, :size).from(0).to(1)
      end
    end
  end

  # The first line after the LCD goes on has no mode 2 (plan 10).
  describe '#skip_line' do
    subject(:search) { described_class.new(ObjectMemoryImage.with([16, 80, 0, 0])) }

    it 'finds nothing in this line, and goes on in the next', :aggregate_failures do
      search.start(0, 0)
      search.skip_line

      expect { search.catch_up(84) }.not_to change(search, :size).from(0)
      search.start(1, 456)
      expect { search.catch_up(456 + 84) }.to change(search, :size).to(1)
    end
  end

  # https://gbdev.io/pandocs/OAM_DMA_Transfer.html
  describe '#hide_objects' do
    subject(:search) { described_class.new(ObjectMemoryImage.with(*Array.new(6) { [16, 80, 0, 0] })) }

    # The dots of the objects are 2, 4, 6, 8, 10 and 12. Gambatte's `oamdma/late_sp*` judge both ends:
    # https://github.com/pokemon-speedrunning/gambatte-core/tree/master/test/hwtests/oamdma
    it 'finds none of those whose dots are after the first, and up to 2 after the last' do
      search.hide_objects(4, 8)
      search.start(0, 0)
      search.catch_up(84)

      expect(search.addresses.first(search.size)).to eq([0, 4, 20])
    end

    it 'keeps those that it found before' do
      search.start(0, 0)
      search.catch_up(6)
      search.hide_objects(5, 644)
      search.catch_up(84)

      expect(search.addresses.first(search.size)).to eq([0, 4])
    end
  end

  # https://gbdev.io/pandocs/CGB_Registers.html#ff4d--spd-cgb-mode-only-prepare-speed-switch
  describe '#hide_objects_in_pause' do
    subject(:search) { described_class.new(ObjectMemoryImage.with(*Array.new(6) { [16, 80, 0, 0] })) }

    it 'finds none of those whose dots are after the first, and up to 2 after the last' do
      search.hide_objects_in_pause(4, 8)
      search.start(0, 0)
      search.catch_up(84)

      expect(search.addresses.first(search.size)).to eq([0, 4, 20])
    end

    it 'does not give back those that an OAM DMA hides' do
      search.hide_objects(0, 8)
      search.hide_objects_in_pause(0, 2)
      search.start(0, 0)
      search.catch_up(84)

      expect(search.addresses.first(search.size)).to eq([20])
    end
  end
end

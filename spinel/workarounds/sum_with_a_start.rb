# frozen_string_literal: true

# Spinel refuses `sum` with a start over `each_with_index`, as in `Apu#status`. Ruby prints 133.
puts [true, false, true].each_with_index.sum(128) { |playing, number| playing ? 1 << number : 0 }

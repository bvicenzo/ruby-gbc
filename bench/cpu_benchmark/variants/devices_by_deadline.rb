# frozen_string_literal: true

# The timer and the serial port are only called when the nearest of their deadlines comes, and not after each
# instruction. The interrupt controller keeps that deadline, and a device tells it when its own changes.
module Ruby
  module Gbc
    class InterruptController
      def next_deadline = @next_deadline || NEVER

      def deadline_changed
        @next_deadline = @devices.map(&:deadline).min
      end
    end
  end
end

%w[timer.rb serial.rb].each do |file|
  CpuBenchmark::SourceRewrite
    .load(file, { /^( +)(@deadline = .*)\n/ => "\\1\\2\n\\1@interrupts.deadline_changed\n" })
end
CpuBenchmark::SourceRewrite.load(
  'console.rb',
  {
    /^        catch_up_devices\(next_look_at_interrupts\)\n/ => <<~RUBY.gsub(/^(?=.)/, '        ')
      dot = next_look_at_interrupts
      catch_up_devices(dot) if dot >= @interrupts.next_deadline
    RUBY
  }
)

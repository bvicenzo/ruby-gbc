# frozen_string_literal: true

require 'json'

module FrameBenchmark
  ProfileSample = Data.define(:component, :code, :weight)

  # How many times the processor was found in a method, on behalf of a component. A method of Ruby itself, such as
  # `Integer#+`, may work for several.
  class ProfileSample
    def self.list_from_json(line) = JSON.parse(line, symbolize_names: true).map { |sample| new(**sample) }

    def to_json(*) = to_h.to_json(*)
  end
end

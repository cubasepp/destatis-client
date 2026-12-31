# frozen_string_literal: true

require "csv"

module Destatis
  class Table
    PATH = "data/table"

    def initialize(client, name, **params)
      @client = client
      @params = { name: name, **params }
    end

    def rows
      CSV.parse(content, col_sep: ";")
    end

    def content
      json.dig("Object", "Content") || raise(Error, json.dig("Status", "Content"))
    end

    def json
      @json ||= @client.post(PATH, @params)
    end
  end
end

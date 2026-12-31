# frozen_string_literal: true

require "csv"
require "zip"

module Destatis
  class Download
    def initialize(client, path, **params)
      @client = client
      @path = path
      @params = params
    end

    def content
      @content ||= @client.download(@path, @params)
    end

    def save(path)
      File.binwrite(path, content)
    end

    # One hash per value. Only for format: "ffcsv".
    def records
      CSV.parse(unzipped, headers: true, col_sep: ";").map do |row|
        row.to_h.merge("value" => number(row["value"]))
      end
    end

    private

    def unzipped
      Zip::File.open_buffer(content) do |zip|
        return zip.read(zip.entries.first).force_encoding("UTF-8").delete_prefix("\uFEFF")
      end
    end

    # Destatis marks a missing value with a sign such as "..." or "/".
    def number(value)
      Float(value.to_s.tr(",", "."), exception: false)
    end
  end
end

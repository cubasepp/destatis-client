# frozen_string_literal: true

require "net/http"

module Destatis
  class Http
    def post(path, headers:, form:)
      headers = { "Content-Type" => "application/x-www-form-urlencoded", **headers }
      response = Net::HTTP.post(URI("#{URL}/#{path}"), URI.encode_www_form(form), headers)
      raise Error, "HTTP #{response.code}" if response.is_a?(Net::HTTPServerError)

      response
    end
  end
end

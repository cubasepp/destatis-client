# frozen_string_literal: true

require "json"

module Destatis
  URL = "https://genesis.destatis.de/genesisWS/rest/2020"

  class Client
    JOB_STARTED = 99
    NOTHING_FOUND = 104

    def initialize(username:, password:, http:)
      @username = username
      @password = password
      @http = http
    end

    def logincheck(**params)
      post("helloworld/logincheck", params)["Status"]
    end

    def cubes(selection, **params)
      list("catalogue/cubes", selection: selection, **params)
    end

    def values(variable, **params)
      list("catalogue/values2variable", name: variable, **params)
    end

    def results(selection, **params)
      list("catalogue/results", selection: selection, area: "user", **params)
    end

    def table(name, **params)
      Table.new(self, name, **params)
    end

    def table_metadata(name, **params)
      json = post("metadata/table", name: name, **params)
      json["Object"] || raise(Error, json.dig("Status", "Content"))
    end

    def table_file(name, **params)
      Download.new(self, "data/tablefile", name: name, **params)
    end

    def cube_file(name, **params)
      Download.new(self, "data/cubefile", name: name, **params)
    end

    def result_file(name, **params)
      Download.new(self, "data/resultfile", name: name, **params)
    end

    def post(path, params)
      parse(request(path, params))
    end

    # The file itself, or JSON when there is none.
    def download(path, params)
      body = request(path, params)
      return body unless body.start_with?("{")

      status = parse(body)["Status"]
      raise (status["Code"] == JOB_STARTED ? JobStarted : Error), status["Content"]
    end

    private

    def list(path, params)
      json = post(path, params)
      return [] if json.dig("Status", "Code") == NOTHING_FOUND

      json["List"] || raise(Error, json.dig("Status", "Content"))
    end

    def request(path, params)
      headers = { "username" => @username, "password" => @password }
      @http.post(path, headers: headers, form: { language: "en", **params }).body
    end

    def parse(body)
      json = JSON.parse(body)
      # A refused login answers without the "Status" wrapper.
      raise Error, json["Content"] if json["Type"] == "ERROR"

      json
    rescue JSON::ParserError
      raise Error, "GENESIS-Online did not answer with JSON"
    end
  end
end

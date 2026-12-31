# frozen_string_literal: true

require_relative "destatis/version"
require_relative "destatis/error"
require_relative "destatis/http"
require_relative "destatis/client"
require_relative "destatis/table"
require_relative "destatis/download"

module Destatis
  class << self
    attr_accessor :token, :http

    def configure
      yield self
    end

    # The API takes the token in place of the username, with an empty password.
    def new(token: self.token, username: token, password: "", http: self.http || Http.new)
      Client.new(username: username, password: password, http: http)
    end
  end
end

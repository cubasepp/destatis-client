# frozen_string_literal: true

require "minitest/autorun"
require "destatis"

class ConfigureTest < Minitest::Test
  class FakeHttp
    attr_reader :path, :headers, :form

    def post(path, headers:, form:)
      @path = path
      @headers = headers
      @form = form
      Struct.new(:body).new({ Object: { Content: "2025;January;120.3\n" } }.to_json)
    end
  end

  def teardown
    Destatis.token = nil
    Destatis.http = nil
  end

  def test_uses_the_configured_token_and_http
    http = FakeHttp.new
    Destatis.configure do |config|
      config.token = "secret"
      config.http = http
    end

    assert_equal [%w[2025 January 120.3]], Destatis.new.table("61111-0002").rows
    assert_equal "data/table", http.path
    assert_equal "secret", http.headers["username"]
    assert_equal({ name: "61111-0002", language: "en" }, http.form)
  end

  def test_an_argument_wins_over_the_configuration
    Destatis.token = "configured"
    http = FakeHttp.new

    Destatis.new(token: "given", http: http).table("61111-0002").rows

    assert_equal "given", http.headers["username"]
  end
end

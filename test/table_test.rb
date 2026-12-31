# frozen_string_literal: true

require "minitest/autorun"
require "webmock/minitest"
require "destatis"

class TableTest < Minitest::Test
  def setup
    @table = Destatis.new(token: "secret").table("61111-0002", startyear: 2025, endyear: 2026)
  end

  def test_sends_the_token_as_username_and_the_parameters_as_form
    request = stub_table(content: "").with(
      headers: { "username" => "secret", "password" => "", "Content-Type" => "application/x-www-form-urlencoded" },
      body: { name: "61111-0002", language: "en", startyear: "2025", endyear: "2026" }
    )

    @table.rows

    assert_requested request
  end

  def test_rows_splits_the_table_into_arrays
    stub_table(content: "2025;January;120.3;+2.3;-0.2\n2026;January;122.8;+2.1;+0.1\n")

    assert_equal [%w[2025 January 120.3 +2.3 -0.2], %w[2026 January 122.8 +2.1 +0.1]], @table.rows
  end

  def test_asks_only_once
    request = stub_table(content: "2025;January;120.3\n")

    2.times { @table.rows }

    assert_requested request, times: 1
  end

  def test_raises_the_message_of_a_refused_login
    stub_answer(404, { Code: 2, Content: "Your username/token or password is wrong.", Type: "ERROR" }.to_json)

    error = assert_raises(Destatis::Error) { @table.rows }
    assert_equal "Your username/token or password is wrong.", error.message
  end

  def test_raises_the_status_message_when_the_answer_has_no_table
    stub_answer(200, { Status: { Code: 104, Content: "No matching objects." }, Object: nil }.to_json)

    error = assert_raises(Destatis::Error) { @table.rows }
    assert_equal "No matching objects.", error.message
  end

  def test_raises_the_status_of_a_server_error
    stub_answer(503, "<html></html>")

    error = assert_raises(Destatis::Error) { @table.rows }
    assert_equal "HTTP 503", error.message
  end

  def test_raises_when_the_answer_is_not_json
    stub_answer(200, "<html></html>")

    error = assert_raises(Destatis::Error) { @table.rows }
    assert_equal "GENESIS-Online did not answer with JSON", error.message
  end

  private

  def stub_table(content:)
    stub_answer(200, { Status: { Code: 0 }, Object: { Content: content } }.to_json)
  end

  def stub_answer(status, body)
    stub_request(:post, "https://genesis.destatis.de/genesisWS/rest/2020/data/table").to_return(status: status, body: body)
  end
end

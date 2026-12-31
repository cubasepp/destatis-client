# frozen_string_literal: true

require "minitest/autorun"
require "webmock/minitest"
require "destatis"

class ClientTest < Minitest::Test
  def setup
    @client = Destatis.new(token: "secret")
  end

  def test_logincheck_returns_the_message
    stub_answer("helloworld/logincheck", { Status: "You have been logged in", Username: "secret" })

    assert_equal "You have been logged in", @client.logincheck
  end

  def test_cubes_lists_the_selection
    request = stub_answer("catalogue/cubes", { Status: { Code: 0 }, List: [{ Code: "61221BJ002" }] })
      .with(body: { language: "en", selection: "61*", pagelength: "250" })

    assert_equal [{ "Code" => "61221BJ002" }], @client.cubes("61*", pagelength: 250)
    assert_requested request
  end

  def test_values_lists_the_values_of_a_variable
    stub_answer("catalogue/values2variable", { Status: { Code: 0 }, List: [{ Code: "STLAH003" }] })
      .with(body: { language: "en", name: "STLAH" })

    assert_equal [{ "Code" => "STLAH003" }], @client.values("STLAH")
  end

  def test_results_looks_in_the_area_of_the_user
    stub_answer("catalogue/results", { Status: { Code: 0 }, List: [{ Code: "61111-0006_123" }] })
      .with(body: { language: "en", selection: "61111-0006_123", area: "user" })

    assert_equal [{ "Code" => "61111-0006_123" }], @client.results("61111-0006_123")
  end

  def test_a_list_without_a_match_is_empty
    stub_answer("catalogue/results", { Status: { Code: 104, Content: "No matching objects." }, List: nil })

    assert_empty @client.results("61111-0006_123")
  end

  def test_a_list_raises_any_other_message
    stub_answer("catalogue/cubes", { Status: { Code: -1, Content: "System error" } })

    error = assert_raises(Destatis::Error) { @client.cubes("61*") }
    assert_equal "System error", error.message
  end

  def test_table_metadata_returns_the_object
    stub_answer("metadata/table", { Status: { Code: 0 }, Object: { Code: "51000-0017" } })

    assert_equal({ "Code" => "51000-0017" }, @client.table_metadata("51000-0017"))
  end

  def test_table_metadata_raises_for_an_unknown_table
    stub_answer("metadata/table", { Status: { Code: 104, Content: "No matching objects." }, Object: nil })

    assert_raises(Destatis::Error) { @client.table_metadata("unknown") }
  end

  def test_signs_in_with_username_and_password
    request = stub_answer("helloworld/logincheck", { Status: "ok" })
      .with(headers: { "username" => "user", "password" => "pass" })

    Destatis.new(username: "user", password: "pass").logincheck

    assert_requested request
  end

  private

  def stub_answer(path, json)
    stub_request(:post, "#{Destatis::URL}/#{path}").to_return(body: json.to_json)
  end
end

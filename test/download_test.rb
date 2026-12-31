# frozen_string_literal: true

require "minitest/autorun"
require "tmpdir"
require "webmock/minitest"
require "destatis"

class DownloadTest < Minitest::Test
  FFCSV = "\uFEFFtime;1_variable_attribute_code;1_variable_attribute_label;value\n" \
    "2022;05;Baden-Württemberg;211,8\n2022;06;Hessen;1045\n2023;06;Hessen;...\n"

  def setup
    @client = Destatis.new(token: "secret")
  end

  def test_saves_the_bytes_of_a_table
    request = stub_file("data/tablefile", "PK\x03\xFF".b)
      .with(body: { language: "en", name: "61111-0004", format: "xlsx" })

    Dir.mktmpdir do |dir|
      @client.table_file("61111-0004", format: "xlsx").save("#{dir}/table.xlsx")

      assert_equal "PK\x03\xFF".b, File.binread("#{dir}/table.xlsx")
    end
    assert_requested request
  end

  def test_downloads_a_cube_and_a_result
    stub_file("data/cubefile", "* cube")
    stub_file("data/resultfile", "result")

    assert_equal "* cube", @client.cube_file("61221BJ002").content
    assert_equal "result", @client.result_file("61111-0006_123").content
  end

  def test_records_returns_one_hash_per_value
    stub_file("data/tablefile", zip(FFCSV))

    records = @client.table_file("61111-0006", format: "ffcsv").records

    assert_equal(
      { "time" => "2022", "1_variable_attribute_code" => "05",
        "1_variable_attribute_label" => "Baden-Württemberg", "value" => 211.8 },
      records.first
    )
    assert_equal [211.8, 1045.0, nil], records.map { |record| record["value"] }
  end

  def test_raises_the_message_when_there_is_no_file
    stub_file("data/tablefile", { Status: { Code: 104, Content: "No matching objects." } }.to_json)

    error = assert_raises(Destatis::Error) { @client.table_file("unknown").content }
    assert_equal "No matching objects.", error.message
  end

  def test_a_started_job_knows_the_name_of_its_result
    message = "Der Bearbeitungsauftrag wurde erstellt. Die Tabelle kann in Kürze als Ergebnis mit folgendem " \
      "Namen abgerufen werden: 12531-0043_175879554 (Mindestens ein Parameter wurde angepasst.)"
    stub_file("data/tablefile", { Status: { Code: 99, Content: message } }.to_json)

    job = assert_raises(Destatis::JobStarted) { @client.table_file("12531-0043", job: true).content }
    assert_equal "12531-0043_175879554", job.name
  end

  private

  def stub_file(path, body)
    stub_request(:post, "#{Destatis::URL}/#{path}").to_return(body: body)
  end

  def zip(csv)
    Zip::OutputStream.write_buffer do |zip|
      zip.put_next_entry("table_flat.csv")
      zip.write(csv)
    end.string
  end
end

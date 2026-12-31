# destatis-client

Reads data from [GENESIS-Online](https://genesis.destatis.de), the database of the German Federal
Statistical Office (Destatis).

This is an unofficial Ruby port of the Python examples in
[StatistischesBundesamt/GENESIS-Online](https://github.com/StatistischesBundesamt/GENESIS-Online).
It is not affiliated with or endorsed by Destatis.

## Installation

```ruby
gem "destatis-client", github: "cubasepp/destatis-client"
```

## Usage

You need a free GENESIS-Online account. The API token is shown under "Web service interface (API)"
after signing in.

```ruby
require "destatis"

Destatis.configure do |config|
  config.token = ENV["DESTATIS_TOKEN"]
end

destatis = Destatis.new
```

Every method takes further keywords and sends them as parameters of the API method, see the
[API guide](https://genesis.destatis.de/datenbank/online/docs/GENESIS-Webservices_Introduction.pdf).
`language` is `"en"` unless you pass another one.

| Method | API method | Returns |
|---|---|---|
| `logincheck` | `helloworld/logincheck` | the message, also for a wrong token |
| `cubes("61*")` | `catalogue/cubes` | array of hashes |
| `values("STLAH")` | `catalogue/values2variable` | array of hashes |
| `results("*")` | `catalogue/results` | array of hashes |
| `table_metadata("51000-0017")` | `metadata/table` | hash |
| `table("61111-0002")` | `data/table` | table |
| `table_file("61111-0002")` | `data/tablefile` | file |
| `cube_file("61221BJ002")` | `data/cubefile` | file |
| `result_file("61111-0006_123")` | `data/resultfile` | file |

Lists hold 100 entries unless you pass `pagelength`.

### Tables

```ruby
table = destatis.table("61111-0002", startyear: 2025, endyear: 2026)

table.rows    # the table as arrays, title and header lines included
table.content # the same as CSV text
table.json    # the whole answer
```

### Files

```ruby
destatis.table_file("61111-0004", startyear: 2025, format: "xlsx").save("table.xlsx")
destatis.cube_file("61221BJ002").save("cube.csv")
```

`content` returns the bytes instead. Tables in a CSV format arrive as a ZIP archive.

With `format: "ffcsv"`, `records` unpacks the archive and returns one hash per value. `value` is a
number, or `nil` where Destatis has none.

```ruby
file = destatis.table_file("61111-0002", startyear: 2025, format: "ffcsv")
file.records.first["value"]
```

### Large tables

Split a table that is too large for one request, and add up the records:

```ruby
records = [[2020, 2023], [2024, 2026]].flat_map do |startyear, endyear|
  destatis.table_file("61111-0006", startyear:, endyear:, classifyingvariable1: "CC13Z1", format: "ffcsv").records
end
```

Or let Destatis queue it with `job: true`. That needs your username and password, a token is refused.

```ruby
destatis = Destatis.new(username: "...", password: "...")

begin
  records = destatis.table_file("61111-0006", format: "ffcsv", job: true).records
rescue Destatis::JobStarted => job
  sleep 10 while destatis.results(job.name).empty?
  records = destatis.result_file(job.name, format: "ffcsv").records
end
```

### Errors

`Destatis::Error` carries the message from Destatis, for example for a wrong token or an unknown
table. A list without a match is empty.

### Your own HTTP client

Requests go through `Net::HTTP`. To use another client, set an object that answers
`post(path, headers:, form:)` with a response that has a `body`. `path` is relative to
`Destatis::URL`, and `form` has to be sent form-encoded. Return 4xx responses instead of raising,
so that the message from Destatis is kept, and raise for 5xx.

```ruby
Destatis.configure do |config|
  config.http = MyHttp.new
end
```

`Destatis.new(token:, http:)` takes both for a single client, too.

## Licence

The code is under the MIT licence. The data is under the
[Data licence Germany – attribution – version 2.0](https://www.govdata.de/dl-de/by-2-0): name the
Federal Statistical Office as the source when you publish it.

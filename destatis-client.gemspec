# frozen_string_literal: true

require_relative "lib/destatis/version"

Gem::Specification.new do |spec|
  spec.name = "destatis-client"
  spec.version = Destatis::VERSION
  spec.authors = ["cubasepp"]
  spec.summary = "Unofficial client for GENESIS-Online, the database of the German Federal Statistical Office"
  spec.homepage = "https://github.com/cubasepp/destatis-client"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.2"
  spec.files = Dir["lib/**/*.rb", "README.md", "LICENSE.txt"]

  spec.add_dependency "csv", "~> 3.0"
  spec.add_dependency "rubyzip", "~> 3.0"
end

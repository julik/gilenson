# frozen_string_literal: true

require_relative "lib/gilenson/version"

Gem::Specification.new do |spec|
  spec.name = "gilenson"
  spec.version = Gilenson::VERSION
  spec.authors = ["Julik Tarkhanov", "Danil Ivanov", "Yaroslav Markin", "y8", "Ivan Samsonov"]
  spec.email = ["me@julik.nl"]
  spec.license = "MIT"
  spec.summary = "Гиленсон - улучшайзер русской типографики"
  spec.description = "Обработчик типографских символов в HTML согласно общепринятым правилам"

  spec.homepage = "https://github.com/julik/gilenson"
  # The homepage link on rubygems.org only appears if you add homepage_uri. Just spec.homepage is not enough.
  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/master/CHANGELOG.md"
  spec.metadata["allowed_push_host"] = "https://rubygems.org"
  spec.metadata["rubygems_mfa_required"] = "true"

  spec.required_ruby_version = ">= 3.2"

  spec.files = Dir.chdir(__dir__) { Dir["lib/**/*.rb", "exe/*", "README.md", "CHANGELOG.md"] }
  spec.bindir = "exe"
  spec.executables = ["gilensize"]
  spec.require_paths = ["lib"]

  spec.add_dependency "nokogiri", "~> 1.18"
end

# frozen_string_literal: true

require_relative "lib/rails_x402/version"

Gem::Specification.new do |spec|
  spec.name = "rails_x402"
  spec.version = RailsX402::VERSION
  spec.authors = ["Daniel Rodriguez"]
  spec.email = ["your.email@example.com"]

  spec.summary = "HTTP 402 Payment Required middleware for Rails applications"
  spec.description = "A Rack middleware that handles HTTP 402 Payment Required responses " \
                     "with configurable payment gateways, cryptocurrency wallets, and pricing options. " \
                     "Seamlessly integrates with Rails 7+ and 8+ applications."
  spec.homepage = "https://github.com/Danrod16/rails_x402"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.1.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/Danrod16/rails_x402"
  spec.metadata["changelog_uri"] = "https://github.com/Danrod16/rails_x402/blob/main/CHANGELOG.md"

  # Specify which files should be added to the gem when it is released.
  spec.files = Dir.chdir(__dir__) do
    `git ls-files -z`.split("\x0").reject do |f|
      (File.expand_path(f) == __FILE__) ||
        f.start_with?(*%w[bin/ test/ spec/ features/ .git .circleci appveyor])
    end
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  # Runtime dependencies
  spec.add_dependency "actionpack", ">= 7.0"
  spec.add_dependency "activesupport", ">= 7.0"
  spec.add_dependency "rack", ">= 2.0"
  spec.add_dependency "railties", ">= 7.0"

  # Development dependencies
  spec.add_development_dependency "bundler", "~> 2.0"
  spec.add_development_dependency "rake", "~> 13.0"
  spec.add_development_dependency "rspec", "~> 3.0"
  spec.add_development_dependency "rubocop", "~> 1.21"
  spec.add_development_dependency "rubocop-rspec", "~> 2.0"

  spec.metadata["rubygems_mfa_required"] = "true"
end

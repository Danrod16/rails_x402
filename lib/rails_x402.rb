# frozen_string_literal: true

require_relative "rails_x402/version"
require_relative "rails_x402/configuration"
require_relative "rails_x402/money"
require_relative "rails_x402/response"
require_relative "rails_x402/verifier"
require_relative "rails_x402/middleware"

module RailsX402
  class Error < StandardError; end

  class << self
    attr_writer :configuration

    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield(configuration) if block_given?
    end

    def reset_configuration!
      @configuration = Configuration.new
    end
  end
end

# Load Rails integrations if Rails is present
if defined?(Rails::Railtie)
  require_relative "rails_x402/railtie"
  require_relative "rails_x402/controller_concern"
end

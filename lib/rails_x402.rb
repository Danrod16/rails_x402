# frozen_string_literal: true

require_relative "rails_x402/version"
require_relative "rails_x402/configuration"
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

# Load Railtie if Rails is present
require_relative "rails_x402/railtie" if defined?(Rails::Railtie)
